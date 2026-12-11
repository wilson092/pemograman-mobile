from fastapi import APIRouter, Depends, Query
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import TrackedCity, WeatherRule
from app.routers.auth import get_optional_actor
from app.schemas import DailyForecastResponse, HourlyForecastResponse, WeatherResponse
from app.weather_service import OpenWeatherService

router = APIRouter(prefix="/api/v1/weather", tags=["weather"])


@router.get("/tracked-cities")
def public_tracked_cities(db: Session = Depends(get_db)) -> list[dict]:
    """Return tracked cities ordered by search frequency."""
    rows = db.scalars(select(TrackedCity).order_by(TrackedCity.search_count.desc(), TrackedCity.id)).all()
    return [
        {
            "id": r.id,
            "city": r.city,
            "country_code": r.country_code,
            "latitude": r.latitude,
            "longitude": r.longitude,
            "search_count": r.search_count,
            "last_searched_by": r.last_searched_by,
            "last_searched_at": r.last_searched_at,
        }
        for r in rows
    ]


@router.get("/rules")
def public_weather_rules(db: Session = Depends(get_db)) -> list[dict]:
    """Return active weather risk rules for the mobile application."""
    rows = db.scalars(select(WeatherRule).order_by(WeatherRule.id)).all()
    return [
        {
            "id": r.id,
            "name": r.name,
            "min_temperature": r.min_temperature,
            "max_temperature": r.max_temperature,
            "level": r.level,
        }
        for r in rows
    ]


@router.get("/current", response_model=WeatherResponse)
async def current_weather(
    city: str = Query(min_length=1, max_length=120),
    actor_email: str = Depends(get_optional_actor),
) -> WeatherResponse:
    return await OpenWeatherService().current(city, actor_email=actor_email)


@router.get("/current/near", response_model=WeatherResponse)
async def current_weather_near(
    lat: float = Query(ge=-90, le=90),
    lon: float = Query(ge=-180, le=180),
    actor_email: str = Depends(get_optional_actor),
) -> WeatherResponse:
    return await OpenWeatherService().current_near_coordinates(lat, lon, actor_email=actor_email)


@router.get("/forecast")
async def weather_forecast(city: str = Query(min_length=1, max_length=120)) -> dict[str, list[dict]]:
    hourly, daily = await OpenWeatherService().forecast(city)
    return {
        "hourly": [x.model_dump() for x in hourly],
        "daily": [x.model_dump() for x in daily],
    }
