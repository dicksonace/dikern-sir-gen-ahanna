#!/bin/sh
# Cache config, routes and views from the mounted .env, then start the role's command.
set -e
php artisan optimize >/dev/null
exec "$@"
