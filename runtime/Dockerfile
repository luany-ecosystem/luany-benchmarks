FROM dunglas/frankenphp:1-php8.3-alpine
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer
RUN cp "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini" && apk add --no-cache git unzip
COPY bench.ini $PHP_INI_DIR/conf.d/zz-bench.ini
COPY Caddyfile /etc/frankenphp/Caddyfile
