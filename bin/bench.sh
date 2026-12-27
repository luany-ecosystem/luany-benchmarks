#!/bin/bash
# bench.sh <label> <port> [endpoints...]   (CONTAINER=name when it is not bench-<label>)
# For each endpoint: 2000 warm-up requests, then the median of 3 runs of $DURATION s (default 15),
# $CONNECTIONS keep-alive connections (default 32). ab runs in a container pinned to CPU $CLIENT_CPU (default 8).
# Output: <label> <endpoint> <req/s> <p99 ms> <non-2xx> <server memory>
label=$1; port=$2; shift 2; eps=${*:-json db view}
ab() { docker run --rm --network host --cpuset-cpus="${CLIENT_CPU:-8}" httpd:2.4-alpine ab "$@"; }
for ep in $eps; do
  url=http://127.0.0.1:$port/$ep
  ab -q -k -c "${CONNECTIONS:-32}" -n 2000 "$url" >/dev/null 2>&1
  res=()
  for r in 1 2 3; do
    out=$(ab -q -k -c "${CONNECTIONS:-32}" -t "${DURATION:-15}" -n 100000000 "$url" 2>/dev/null)
    rps=$(echo "$out" | awk '/Requests per second/ {print $4}')
    p99=$(echo "$out" | awk '/ 99%/ {print $2}')
    bad=$(echo "$out" | awk '/Non-2xx/ {print $3}')
    res+=("$rps ${p99:-?} ${bad:-0}")
  done
  med=$(printf '%s\n' "${res[@]}" | sort -n | sed -n 2p)
  mem=$(docker stats --no-stream --format '{{.MemUsage}}' "${CONTAINER:-bench-$label}" 2>/dev/null | cut -d/ -f1 | tr -d ' ')
  echo "$label $ep $med ${mem:-?}"
done
