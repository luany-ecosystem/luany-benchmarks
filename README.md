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
| [`luany`](apps/luany) | luany/framework 1.14 | QueryBuilder | LTE | skeleton as shipped |
| [`symfony`](apps/symfony) | Symfony 7.4 | Doctrine DBAL | Twig | |
| [`laravel`](apps/laravel) | Laravel 13.49 | Query builder | Blade | `web` route group |

Each framework runs **as shipped**, with its own production optimizations:
- every app: `composer install --no-dev --classmap-authoritative`;
- Laravel: `artisan optimize`;
- Symfony: `cache:warmup`;
- Luany: `route:cache`.

The Laravel and Luany routes start a session by default (file driver); Symfony and Slim do not.

**Runtime:** FrankenPHP 1 with PHP 8.3, production `php.ini`, opcache without timestamp checks ([`runtime/`](runtime)).
The server is pinned to 4 CPUs and 1 GB. The client (`ab`, in a container) runs on a separate CPU.
Each endpoint gets 2 000 warm-up requests, then the median of 3 runs of 15 s with 32 keep-alive connections.

## Results — 2026-12-26

Requests per second, higher is better. Laptop, WSL2 + Docker 29, 16 CPUs (4 for the server).
Absolute numbers depend on the machine. **Compare the ratios.**

| | `/json` | `/db` | `/view` |
|---|---:|---:|---:|
| PHP, no framework | 5 463 | 1 188 | 1 307 |
| Slim 4 | 2 249 | 1 176 | 1 213 |
| Symfony 7.4 | 1 461 | 778 | 771 |
| **Luany 1.14** | **961** | **729** | **596** |
| Laravel 13 | 373 | 199 | 202 |

Repeated runs on this machine vary by about ±20%. The Luany and Laravel numbers also include writing a session
file on every request: `ab` sends no cookies, so each request is a new visitor, which is also what bots and API
clients look like. The memory column in the raw results includes the page cache of those files.

Raw output: [`results/`](results).

### Luany experiments

[`bin/luany-variants.sh`](bin/luany-variants.sh) measures three changes planned for Luany, applied by hand to copies of the app:

| Luany | `/json` | `/db` | `/view` |
|---|---:|---:|---:|
| A — as shipped | 961 | 729 | 596 |
| B — session only when used | 2 170 | 1 167 | 1 325 |
| C — B + no `.env` parsing | 3 258 | 1 489 | 1 185 |
| D — C + worker mode (naive) | **5 297** | **3 317** | **3 220** |

Medians of three measurements for B and C on `/db` and `/view` (see the raw file). Between B and C, only
`/json` shows a difference larger than the noise.

- **B — no session on requests that don't use it.** Today the CSRF middleware starts a session, a session file and a cookie on every request.
- **C — B + no `.env` parsing per request** (values from the environment, as a compiled env cache would).
- **D — C + FrankenPHP worker mode.** A naive loop that boots once ([`experiments/luany-worker.php`](experiments/luany-worker.php)). **Not safe:** sessions stop persisting in this mode, which is why worker mode needs per-request state resets before it ships.

## Run it

Requirements: Docker, about 2 GB of disk, and a CPU with at least 9 cores, or set `SERVER_CPUS` / `CLIENT_CPU`.
Under WSL, clone into the Linux filesystem (`~/…`), **not** `/mnt/c`: mounted Windows folders make every app several times slower.

```bash
git clone https://github.com/luany-ecosystem/luany-benchmarks.git && cd luany-benchmarks
bin/run.sh                  # all apps, ~15 min → results/<date>-<host>.txt
bin/run.sh luany slim       # some apps
bin/luany-variants.sh       # the Luany experiments (after bin/run.sh luany)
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
bin/luany-variants.sh Luany experiments B, C, D
data/make-db.php      creates data/bench.sqlite
results/              raw results, one file per run
```

## Caveats

- `ab` uses one CPU. Above roughly 20 000 req/s the client, not the server, becomes the limit; a multi-threaded client (`oha`, `wrk`) is planned.
- SQLite keeps the database out of the picture on purpose: no network, no server tuning. MySQL and PostgreSQL variants are welcome.
- One machine, one day. Run it on yours.

## License

MIT
