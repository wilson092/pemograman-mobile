import asyncio

import strawberry

from app.client import BackendApiClient
from app.types import (
    CityDashboardType,
    ForecastType,
    TrackedCityType,
    WeatherType,
)


def _extract_authorization(info: strawberry.Info) -> str | None:
    request = info.context.get("request") if isinstance(info.context, dict) else None
    if request is None:
        return None
    return request.headers.get("authorization")


@strawberry.type
class Query:
    @strawberry.field
    async def weather(self, info: strawberry.Info, city: str) -> WeatherType:
        data = await BackendApiClient(authorization=_extract_authorization(info)).get_weather(city)
        return WeatherType.from_dict(data)

    @strawberry.field
    async def weather_by_coordinates(
        self,
        info: strawberry.Info,
        latitude: float,
        longitude: float,
    ) -> WeatherType:
        data = await BackendApiClient(authorization=_extract_authorization(info)).get_weather_by_coordinates(
            latitude, longitude
        )
        return WeatherType.from_dict(data)

    @strawberry.field
    async def forecast(self, info: strawberry.Info, city: str) -> ForecastType:
        data = await BackendApiClient(authorization=_extract_authorization(info)).get_forecast(city)
        return ForecastType.from_dict(data)

    @strawberry.field
    async def city_dashboard(self, info: strawberry.Info, city: str) -> CityDashboardType:
        client = BackendApiClient(authorization=_extract_authorization(info))
        weather_data, forecast_data = await asyncio.gather(
            client.get_weather(city),
            client.get_forecast(city),
        )
        return CityDashboardType(
            weather=WeatherType.from_dict(weather_data),
            forecast=ForecastType.from_dict(forecast_data),
        )

    @strawberry.field
    async def tracked_cities(self, info: strawberry.Info) -> list[TrackedCityType]:
        rows = await BackendApiClient(authorization=_extract_authorization(info)).list_tracked_cities()
        return [TrackedCityType.from_dict(row) for row in rows]
