#!/bin/sh
set -eu

if [ -z "${APP_KEY:-}" ]; then
    echo "APP_KEY must be set for the web-admin service." >&2
    exit 1
fi

php artisan migrate --force --no-interaction
if [ -n "${ADMIN_EMAIL:-}" ] && [ -n "${ADMIN_PASSWORD:-}" ]; then
    php artisan db:seed --force --no-interaction
fi

exec "$@"