FROM php:8.4-cli AS app

WORKDIR /app

RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    unzip \
    libzip-dev \
    libpq-dev \
    libicu-dev \
    && docker-php-ext-install \
    pdo_mysql \
    pdo_pgsql \
    zip \
    intl \
    bcmath \
    && rm -rf /var/lib/apt/lists/*

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

ENV COMPOSER_ALLOW_SUPERUSER=1

COPY . .

RUN mkdir -p \
    storage/framework/cache/data \
    storage/framework/sessions \
    storage/framework/views \
    storage/logs \
    bootstrap/cache

RUN composer install \
    --no-dev \
    --optimize-autoloader \
    --no-interaction \
    --prefer-dist

FROM node:22-slim AS assets

WORKDIR /app

COPY --from=app /app ./

RUN if [ -f package.json ]; then \
        if [ -f package-lock.json ]; then \
            npm ci; \
        else \
            npm install; \
        fi && \
        npm run build; \
    fi

FROM app

COPY --from=assets /app/public/build ./public/build

RUN php artisan storage:link || true

ENV PORT=3000
ENV PHP_CLI_SERVER_WORKERS=4
ENV LOG_CHANNEL=stderr

EXPOSE 3000

CMD ["sh", "-c", "exec php artisan serve --host=0.0.0.0 --port=$PORT"]