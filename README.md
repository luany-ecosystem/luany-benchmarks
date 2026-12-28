# Luany Benchmarks

> Reproducible performance benchmarks comparing Luany against other PHP frameworks.

The same small application written in each framework, served by the same runtime on the same CPUs,
measured by the same client. One command reproduces every number on this page; please run it,
and open an issue if a framework is configured unfairly.

## What is measured

| Endpoint | What it does |
|---|---|
| `/json` | Returns `{"message":"Hello, World!"}` |
| `/db` | Reads one row by random id from SQLite (10 000 rows) and returns it as JSON |
| `/view` | Reads 10 rows and renders them in a template, with escaping |

| App | Version | Database layer | Templates | Notes |
|---|---|---|---|---|
| [`php`](apps/php) | PHP 8.3 | PDO | plain PHP | no framework, the ceiling |
| [`slim`](apps/slim) | Slim 4.16 | PDO | slim/php-view | micro-framework |
| [`luany`](apps/luany) | luany/framework 1.17 | QueryBuilder | LTE | skeleton as shipped; measured classic and in worker mode |
| [`symfony`](apps/symfony) | Symfony 7.4 | Doctrine DBAL | Twig | |
| [`laravel`](apps/laravel) | Laravel 13.49 | Query builder | Blade | `web` route group |

Each framework runs **as shipped**, with its own production optimizations:
- every app: `composer install --no-dev --classmap-authoritative`;
- Laravel: `artisan optimize`;
- Symfony: `cache:warmup`;
- Luany: `luany optimize` (env, config and route caches; luany/cli 1.17).

The Laravel routes start a session by default (file driver). Luany (since 1.15), Symfony and Slim start one only when it is used.

**Runtime:** FrankenPHP 1 with PHP 8.3, production `php.ini`, opcache without timestamp checks ([`runtime/`](runtime)).
The server is pinned to 4 CPUs and 1 GB. The client (`ab`, in a container) runs on a separate CPU.
Each endpoint gets 2 000 warm-up requests, then the median of 3 runs of 15 s with 32 keep-alive connections.

## Results — 2026-12-27 (second run)

Requests per second, higher is better. Laptop, WSL2 + Docker 29, 16 CPUs (4 for the server).
Absolute numbers depend on the machine. **Compare the ratios.**

| | `/json` | `/db` | `/view` |
|---|---:|---:|---:|
| PHP, no framework | 7 392 | 915 | 1 665 |
| **Luany 1.16, worker mode** | **4 224 – 5 769** | **3 417** | **3 477 – 4 077** |
| Slim 4 | 3 831 | 1 446 | 1 548 |
| **Luany 1.16** | **3 205** | **1 497** | **1 414** |
| Symfony 7.4 | 1 129 | 785 | 691 |
| Laravel 13 | 179 | 158 | 152 |

- **Two measurements for worker mode.** The run gave 5 769 / 1 249 / 3 477. Three short checks right after gave 3 241, 3 554 and 3 275 on `/db`, so the 1 249 was a one-off dip. A full repeat gave 4 224 / 3 417 / 4 077, which is the `/db` figure above. The table shows both where they differ. Both are in the raw file.
- **Classic mode:** Luany and Slim are level within the noise.
- **Worker mode:** Luany serves the same Luany app from memory: 1.1–1.5× Slim on `/json` and about 2.4× on `/db` and `/view`. On `/db` and `/view` it beats plain PHP, which pays for its bootstrap on every request.
- **Noise:** runs on this machine vary by about ±20%, and more on this day. The plain PHP `/json` gave 5 239 in the first run on the same day and 7 392 here.
- **Laravel** includes writing a session file on every request: `ab` sends no cookies, so each request is a new visitor, which is also what bots and API clients look like.

Raw output: [`results/2026-12-27-wsl-laptop-2.txt`](results/2026-12-27-wsl-laptop-2.txt). The first run of the day (Luany 1.15, classic only) is in [`results/2026-12-27-wsl-laptop.txt`](results/2026-12-27-wsl-laptop.txt).

### From Luany 1.14 to 1.15

The first run (2026-12-26) measured Luany 1.14 at **961 / 729 / 596** req/s, last of the frameworks before
Laravel. It found two costs, both removed in luany/framework 1.15 and luany/cli 1.17:

| Luany | `/json` | `/db` | `/view` |
|---|---:|---:|---:|
| 1.14 as shipped (2026-12-26) | 961 | 729 | 596 |
| B — session only when used (by hand, on 1.14) | 2 170 | 1 167 | 1 325 |
| C — B + no `.env` parsing (by hand, on 1.14) | 3 258 | 1 489 | 1 185 |
| **1.15 + `luany optimize` (2026-12-27)** | **2 806** | **1 271** | **1 303** |

- **A session file and cookie on every request.** The CSRF middleware started the session even on GET requests. In 1.15 the session starts on first use.
- **Parsing `.env` and every config file on every request.** `luany optimize` writes them to `storage/cache/` as PHP arrays, which opcache keeps in memory.

1.15 is within the noise of the hand-made variants, so the improvement shipped as measured.

### Worker mode

Since luany/framework 1.16, `public/index.php` hands over to `Worker::run()` when FrankenPHP runs it as a worker. The app boots once and serves every request from memory. After each request `Kernel::reset()` forgets what the request left behind (logged-in user, session, locale, template stacks), and `StateLeakDetector` proves it in the framework, skeleton and starter test suites. `bin/run.sh` measures the same Luany build both ways.

The naive loop measured on 2026-12-26 and in the first run of 2026-12-27 (6 707 / 5 837 / 1 729–2 851 req/s) was faster on `/json` but broke sessions. The shipped worker resets the state after every request and keeps sessions and logins correct.

### Page cache

Since luany/framework 1.17, a route marked `->cache(ttl: …)` is served from the cache until the data it shows changes. `bin/page-cache.sh` measures the same pages with and without it (2026-12-28, Luany 1.18, three runs).

> **Correction.** This section first said "about 30×" and "about 140×". Those figures came from a mistake in the benchmark: the listing sorted 10 000 rows by a column without an index. The table has one now, and these are the figures to use.

Time inside the application, median of 3 × 1 000 requests:

| Page | Rendered | From the cache | |
|---|---:|---:|---:|
| Listing: 3 queries, skeleton layout | 129 – 216 µs | 30 – 46 µs | 4 – 5× |
| The same with a form (its CSRF token opens the visitor's session) | 278 – 568 µs | 106 – 200 µs | about 2.7× |
| Trivial: 20 rows from one query, no layout | 66 – 130 µs | 30 – 45 µs | 2 – 3× |

Over HTTP, requests per second, every request a new visitor:

| | Rendered | From the cache | Gain in each run |
|---|---:|---:|---:|
| Listing, classic | 578 – 745 | 1 635 – 2 094 | 2.4 – 3.2× |
| Listing, worker | 2 248 – 3 018 | 2 521 – 3 742 | 1.1 – 1.3× |
| With a form, classic | 514 – 781 | 871 – 1 685 | 1.6 – 3.1× |
| With a form, worker | 595 – 1 604 | 808 – 1 635 | 0.5 – 2.7× |

- **The more a page costs to render, the more it gains.** A listing with indexed queries is already cheap in worker mode.
- With a form, each new visitor gets a session file, and writing it dominates. In worker mode the runs disagree so much that they show no reliable gain.
- Raw output: [`results/2026-12-28-wsl-laptop-page-cache-indexed.txt`](results/2026-12-28-wsl-laptop-page-cache-indexed.txt).
- The comparison table at the top does not use the page cache, and still shows Luany 1.16.

## Run it

Requirements: Docker, about 2 GB of disk, and a CPU with at least 9 cores, or set `SERVER_CPUS` / `CLIENT_CPU`.
Under WSL, clone into the Linux filesystem (`~/…`), **not** `/mnt/c`: mounted Windows folders make every app several times slower.

```bash
git clone https://github.com/luany-ecosystem/luany-benchmarks.git && cd luany-benchmarks
bin/run.sh                  # all apps (Luany classic and worker), ~25 min → results/<date>-<host>.txt
bin/run.sh luany slim       # some apps
bin/page-cache.sh           # Luany's page cache, ~4 min
```

Settings (environment variables):

| Variable | Default | |
|---|---|---|
| `SERVER_CPUS` | `0-3` | CPUs for the server container |
| `CLIENT_CPU` | `8` | CPU for the `ab` container |
| `DURATION` | `15` | seconds per run (3 runs, median) |
| `CONNECTIONS` | `32` | concurrent keep-alive connections |

To serve one app by hand: `bin/serve.sh luany 8101`, then `curl localhost:8101/view`.

## Layout

```
apps/<name>/          the application (no vendor/; composer.lock pins the versions)
runtime/              FrankenPHP image, php.ini, Caddyfile shared by every app
bin/prep.sh           production build of one app (runs inside the runtime container)
bin/serve.sh          start one app on 127.0.0.1:<port>
bin/bench.sh          measure one running app
bin/run.sh            everything, one app at a time
bin/page-cache.sh     Luany's page cache: in-process (page-cache.php) and over HTTP
data/make-db.php      creates data/bench.sqlite
results/              raw results, one file per run
```

## Caveats

- `ab` uses one CPU. Above roughly 20 000 req/s the client, not the server, becomes the limit; a multi-threaded client (`oha`, `wrk`) is planned.
- SQLite keeps the database out of the picture on purpose: no network, no server tuning. MySQL and PostgreSQL variants are welcome.
- One machine, one day. Run it on yours.

## License

MIT
