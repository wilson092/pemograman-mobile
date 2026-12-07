from fastapi import APIRouter, Query

from app.schemas import DailyForecastResponse, HourlyForecastResponse, WeatherResponse
from app.weather_service import OpenWeatherService

router = APIRouter(prefix="/api/v1/weather", tags=["weather"])


@router.get("/current", response_model=WeatherResponse)
async def current_weather(city: str = Query(min_length=1, max_length=120)) -> WeatherResponse:
    return await OpenWeatherService().current(city)


@router.get("/current/near", response_model=WeatherResponse)
async def current_weather_near(
    lat: float = Query(ge=-90, le=90),
    lon: float = Query(ge=-180, le=180),
) -> WeatherResponse:
    return await OpenWeatherService().current_near_coordinates(lat, lon)


@router.get("/forecast")
async def weather_forecast(city: str = Query(min_length=1, max_length=120)) -> dict[str, list[dict]]:
    hourly, daily = await OpenWeatherService().forecast(city)
    return {
        "hourly": [x.model_dump() for x in hourly],
        "daily": [x.model_dump() for x in daily],
    }
