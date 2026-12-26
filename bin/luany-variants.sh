#!/bin/bash
# luany-variants.sh — the Luany experiments of Luany_Performance_v1 (§2), on copies of apps/luany
# (built first by run.sh). Appends to results/<date>-<host>-luany-variants.txt.
#   B  no session on requests that do not use it   (CsrfMiddleware off: what P1 does without the code)
#   C  B + no .env parsing                          (variables from the container: what P2 does)
#   D  C + naive FrankenPHP worker                  (experiments/luany-worker.php; sessions break, see README)
set -e
cd "$(dirname "$0")/.."
[ -d apps/luany/vendor ] || { echo "build apps/luany first: bin/run.sh luany" >&2; exit 1; }
out="results/$(date +%F)-${RESULTS_NAME:-$(hostname)}-luany-variants.txt"; mkdir -p results
envs="-e APP_NAME=Luany -e APP_ENV=production -e APP_DEBUG=false -e APP_URL=http://localhost -e APP_TIMEZONE=UTC -e APP_LOCALE=en -e LUANY_SYNTAX=en -e DB_CONNECTION=sqlite -e DB_NAME=/bench/bench.sqlite"
clean() { docker run --rm -v "$PWD/apps/$1:/app" luany-bench-runtime sh -c 'find /app/storage/sessions /app/storage/cache/views -mindepth 1 ! -name .gitkeep -delete 2>/dev/null; chown -R '"$(id -u):$(id -g)"' /app'; }
variant() {
  clean luany; [ -d "apps/luany-$1" ] && clean "luany-$1" && rm -rf "apps/luany-$1"
  cp -a apps/luany "apps/luany-$1"
  sed -i 's#^        CsrfMiddleware::class,#        // CsrfMiddleware::class,#' "apps/luany-$1/app/Http/Kernel.php"
}
variant b
bin/serve.sh luany-b 8111 && bin/bench.sh luany-b 8111 | tee -a "$out"; docker rm -f bench-luany-b >/dev/null
variant c; rm "apps/luany-c/.env"
DOCKER_ENV=$envs bin/serve.sh luany-c 8112 && bin/bench.sh luany-c 8112 | tee -a "$out"; docker rm -f bench-luany-c >/dev/null
variant d; rm "apps/luany-d/.env"; cp experiments/luany-worker.php apps/luany-d/public/index.php
DOCKER_ENV=$envs bin/serve.sh luany-d 8113 public/index.php && bin/bench.sh luany-d 8113 | tee -a "$out"; docker rm -f bench-luany-d >/dev/null
for v in b c d; do clean "luany-$v"; rm -rf "apps/luany-$v"; done
echo "→ $out"
