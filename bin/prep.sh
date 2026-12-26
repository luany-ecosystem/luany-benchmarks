#!/bin/sh
# Production build of one app. Runs inside the runtime container with the app at /app.
set -e
cd /app
export COMPOSER_ALLOW_SUPERUSER=1
case "$1" in
  luany)
    cat > .env <<ENV
APP_NAME=Luany
APP_ENV=production
APP_DEBUG=false
APP_URL=http://localhost
APP_TIMEZONE=UTC
APP_LOCALE=en
LUANY_SYNTAX=en
DB_CONNECTION=sqlite
DB_NAME=/bench/bench.sqlite
ENV
    mkdir -p storage/sessions storage/cache/views storage/logs
    composer install -q --no-interaction --no-dev -o --classmap-authoritative
    composer global require -q --no-interaction luany/cli
    "$(composer global config bin-dir --absolute 2>/dev/null)/luany" route:cache >/dev/null
    rm -rf storage/cache/views/* storage/sessions/*
    ;;
  laravel)
    cp .env.example .env
    sed -i -e 's/^APP_ENV=.*/APP_ENV=production/' -e 's/^APP_DEBUG=.*/APP_DEBUG=false/' \
           -e 's/^#* *DB_CONNECTION=.*/DB_CONNECTION=sqlite/' -e 's#^\#* *DB_DATABASE=.*#DB_DATABASE=/bench/bench.sqlite#' \
           -e 's/^SESSION_DRIVER=.*/SESSION_DRIVER=file/' -e 's/^CACHE_STORE=.*/CACHE_STORE=file/' \
           -e 's/^QUEUE_CONNECTION=.*/QUEUE_CONNECTION=sync/' -e 's/^LOG_LEVEL=.*/LOG_LEVEL=error/' .env
    composer install -q --no-interaction --no-dev -o --classmap-authoritative
    php artisan key:generate --force -q
    php artisan optimize:clear -q
    php artisan optimize -q
    ;;
  symfony)
    printf 'APP_ENV=prod\nAPP_DEBUG=0\nAPP_SECRET=%s\nDATABASE_URL="sqlite:////bench/bench.sqlite"\n' "$(php -r 'echo bin2hex(random_bytes(16));')" > .env.local
    composer install -q --no-interaction --no-dev -o --classmap-authoritative
    APP_ENV=prod php bin/console cache:clear -q
    APP_ENV=prod php bin/console cache:warmup -q
    ;;
  slim)
    composer install -q --no-interaction --no-dev -o --classmap-authoritative
    ;;
  php)
    ;;
esac
chown -R "${HOST_UID:-1000}:${HOST_GID:-1000}" /app
