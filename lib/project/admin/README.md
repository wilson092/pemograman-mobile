# WeatherInsight Web Admin (Laravel + Filament)

The Laravel application is scaffolded in `app-project/` using Laravel 13 and Filament 4. Docker Compose runs it at `http://localhost:8080`; `/admin` is the Filament login and `/weather` is a session-authenticated dashboard that requests data from FastAPI server-side.

```sh
cd lib/project/admin/app-project
composer require filament/filament:"^4.0"
php artisan filament:install --panels
php artisan make:filament-user
```

Set `WEB_ADMIN_APP_KEY`, `ADMIN_EMAIL`, and a strong `ADMIN_PASSWORD` in the repository root `.env` before starting Compose; Compose seeds this administrator on startup. Do not use example credentials. Filament resources must call FastAPI endpoints (not connect directly to PostgreSQL). Existing FastAPI admin endpoints are **not authenticated yet** and are not consumed by this dashboard; do not expose those endpoints publicly before authorization is implemented.

The admin Docker image installs PHP `intl` and SQLite support. If running outside Compose, install those extensions and set `FASTAPI_BASE_URL` to the API server address.
