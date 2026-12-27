#!/bin/bash
# luany-variants.sh — Luany experiments not shipped yet, on copies of apps/luany (built first by
# run.sh). Appends to results/<date>-<name>-luany-variants.txt.
#   D  naive FrankenPHP worker (experiments/luany-worker.php) on top of the production build.
#      Sessions break: see the README. Luany_Performance_v1 P3 is the safe version of this.
# Variants B (lazy session) and C (no .env parsing) were measured on Luany 1.14 and ship in
# Luany 1.15 (luany optimize), so the plain apps/luany run now includes them.
set -e
cd "$(dirname "$0")/.."
[ -d apps/luany/vendor ] || { echo "build apps/luany first: bin/run.sh luany" >&2; exit 1; }
out="results/$(date +%F)-${RESULTS_NAME:-$(hostname)}-luany-variants.txt"; mkdir -p results
clean() { docker run --rm -v "$PWD/apps/$1:/app" luany-bench-runtime sh -c 'find /app/storage/sessions /app/storage/cache/views -mindepth 1 ! -name .gitkeep -delete 2>/dev/null; chown -R '"$(id -u):$(id -g)"' /app'; }
clean luany; [ -d apps/luany-d ] && clean luany-d && rm -rf apps/luany-d
cp -a apps/luany apps/luany-d
cp experiments/luany-worker.php apps/luany-d/public/index.php
bin/serve.sh luany-d 8113 public/index.php && bin/bench.sh luany-d 8113 | tee -a "$out"; docker rm -f bench-luany-d >/dev/null
clean luany-d; rm -rf apps/luany-d
echo "→ $out"
