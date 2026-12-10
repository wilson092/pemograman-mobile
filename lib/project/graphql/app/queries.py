import asyncio

import strawberry

from app.client import BackendApiClient
from app.types import (
    CityDashboardType,
    ForecastType,
    TrackedCityType,
    WeatherType,
)


@strawberry.type
class Query:
    @strawberry.field
    async def weather(self, city: str) -> WeatherType:
        data = await BackendApiClient().get_weather(city)
        return WeatherType.from_dict(data)

    @strawberry.field
    async def weather_by_coordinates(self, latitude: float, longitude: float) -> WeatherType:
        data = await BackendApiClient().get_weather_by_coordinates(latitude, longitude)
        return WeatherType.from_dict(data)

    @strawberry.field
    async def forecast(self, city: str) -> ForecastType:
        data = await BackendApiClient().get_forecast(city)
        return ForecastType.from_dict(data)

    @strawberry.field
    async def city_dashboard(self, city: str) -> CityDashboardType:
        client = BackendApiClient()
        weather_data, forecast_data = await asyncio.gather(
            client.get_weather(city),
            client.get_forecast(city),
        )
        return CityDashboardType(
            weather=WeatherType.from_dict(weather_data),
            forecast=ForecastType.from_dict(forecast_data),
        )

    @strawberry.field
    async def tracked_cities(self) -> list[TrackedCityType]:
        rows = await BackendApiClient().list_tracked_cities()
        return [TrackedCityType.from_dict(row) for row in rows]
