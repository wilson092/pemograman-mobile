# FastAPI backend

Run the full stack from repository root with `cp .env.example .env` then `docker compose up --build`. API docs are at <http://localhost:8000/docs>; `GET /health` checks process health. Tables are created at startup for this first development scaffold. A proper revision-based migration system (Alembic) should replace `create_all` before production use.

Weather endpoints:

- `GET /api/v1/weather/current?city=Jakarta`
- `GET /api/v1/weather/forecast?city=Jakarta`
- `GET|POST /api/v1/favorites/{user_id}` or `/api/v1/favorites`
- Admin reads: `/api/v1/admin/users`, `/weather-rules`, `/activity-logs`, `/api-logs`

Set `OPENWEATHER_API_KEY` in the root `.env`; the key is not distributed to Flutter. Weather endpoints return HTTP 503 if the key is absent. Admin routes currently have no authentication/authorization and are development-only. Favorites currently accept a user ID from the request and are not a secure user identity mechanism; add JWT-based authentication before release.

Local tests (Python 3.12): `python -m venv .venv && . .venv/bin/activate && pip install -r requirements.txt && PYTHONPATH=. pytest`.
