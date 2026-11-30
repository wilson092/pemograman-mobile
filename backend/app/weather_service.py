from datetime import datetime

import httpx
from fastapi import HTTPException

from app.config import settings
from app.schemas import DailyForecastResponse, HourlyForecastResponse, WeatherResponse


_POLLUTANT_NAMES = {"pm2_5": "PM2.5", "pm10": "PM10", "so2": "SO₂", "co": "CO", "o3": "O₃", "no2": "NO₂"}
_AQI_CATEGORIES = {1: "Baik", 2: "Cukup", 3: "Sedang", 4: "Buruk", 5: "Sangat Buruk"}


def get_critical_pollutant(components: dict[str, float]) -> tuple[str, str]:
    """Return the most concentrated supported pollutant for display only."""
    available = [
        (float(value), pollutant)
        for pollutant, value in components.items()
        if pollutant in _POLLUTANT_NAMES and isinstance(value, (int, float)) and value >= 0
    ]
    if not available:
        return "Tidak tersedia", ""
    concentration, pollutant = max(available)
    name = _POLLUTANT_NAMES[pollutant]
    return name, f"{name} ({concentration:g} µg/m³)"


class OpenWeatherService:
    def __init__(self, api_key: str | None = None, client: httpx.AsyncClient | None = None):
        self.api_key = api_key if api_key is not None else settings.openweather_api_key
        self.client = client

    async def _get(self, endpoint: str, **params: object) -> dict:
        if not self.api_key:
            raise HTTPException(status_code=503, detail="OPENWEATHER_API_KEY belum dikonfigurasi")
        query = {"appid": self.api_key, "units": "metric", "lang": "id", **params}
        try:
            if self.client:
                response = await self.client.get(f"{settings.openweather_base_url}/{endpoint}", params=query)
            else:
                async with httpx.AsyncClient(timeout=10) as client:
                    response = await client.get(f"{settings.openweather_base_url}/{endpoint}", params=query)
            if response.status_code == 404:
                raise HTTPException(status_code=404, detail="Kota tidak ditemukan di OpenWeather")
            response.raise_for_status()
            return response.json()
        except httpx.HTTPStatusError as error:
            if error.response.status_code == 401:
                raise HTTPException(status_code=502, detail="API key OpenWeather tidak valid") from error
            raise HTTPException(status_code=502, detail="Layanan OpenWeather sedang bermasalah") from error
        except httpx.RequestError as error:
            raise HTTPException(status_code=502, detail="Tidak dapat menghubungi layanan OpenWeather") from error

    async def current(self, city: str) -> WeatherResponse:
        data = await self._get("weather", q=city)
        return await self._weather_response(data, city)

    async def _weather_response(self, data: dict, fallback_city: str) -> WeatherResponse:
        weather = (data.get("weather") or [{}])[0]
        coords = data.get("coord") or {}
        main = data.get("main") or {}
        wind = data.get("wind") or {}
        aqi = None
        aqi_category = "Tidak tersedia"
        critical_parameter = "Tidak tersedia"
        aqi_details = ""
        try:
            air_data = await self._get(
                "air_pollution", lat=coords["lat"], lon=coords["lon"]
            )
            air_item = (air_data.get("list") or [{}])[0]
            components = air_item.get("components") or {}
            raw_aqi = (air_item.get("main") or {}).get("aqi")
            if (
                isinstance(raw_aqi, (int, float))
                and not isinstance(raw_aqi, bool)
                and int(raw_aqi) == raw_aqi
                and int(raw_aqi) in _AQI_CATEGORIES
            ):
                aqi = int(raw_aqi)
                aqi_category = _AQI_CATEGORIES[aqi]
            critical_parameter, aqi_details = get_critical_pollutant(components)
        except (HTTPException, KeyError, IndexError, TypeError, ValueError):
            # Weather remains useful even when air-quality data is unavailable.
            pass
        return WeatherResponse(
            city=data.get("name", fallback_city),
            country_code=(data.get("sys") or {}).get("country", "ID"),
            temperature=float(main.get("temp", 0)),
            condition=str(weather.get("description", "Tidak diketahui")).capitalize(),
            humidity=int(main.get("humidity", 0)),
            pressure=int(main.get("pressure", 0)),
            wind_speed=float(wind.get("speed", 0)),
            latitude=float(coords.get("lat", 0)),
            longitude=float(coords.get("lon", 0)),
            aqi=aqi,
            aqi_category=aqi_category,
            critical_parameter=critical_parameter,
            aqi_details=aqi_details,
        )

    async def current_near_coordinates(self, latitude: float, longitude: float) -> WeatherResponse:
        """Reverse-geocode a map point, then return weather for the named locality."""
        if not self.api_key:
            raise HTTPException(status_code=503, detail="OPENWEATHER_API_KEY belum dikonfigurasi")
        params = {"lat": latitude, "lon": longitude, "limit": 1, "appid": self.api_key}
        try:
            if self.client:
                response = await self.client.get(
                    "https://api.openweathermap.org/geo/1.0/reverse",
                    params=params,
                    timeout=10,
                )
            else:
                async with httpx.AsyncClient(timeout=10) as client:
                    response = await client.get(
                        "https://api.openweathermap.org/geo/1.0/reverse", params=params
                    )
            response.raise_for_status()
            locations = response.json()
        except httpx.HTTPStatusError as error:
            raise HTTPException(status_code=502, detail="Layanan geocoding OpenWeather bermasalah") from error
        except httpx.RequestError as error:
            raise HTTPException(status_code=502, detail="Tidak dapat menghubungi layanan geocoding") from error
        if not locations:
            raise HTTPException(status_code=404, detail="Tidak ada wilayah bernama di sekitar titik ini")
        location = locations[0]
        name = location.get("local_names", {}).get("id") or location.get("name")
        if not name:
            raise HTTPException(status_code=404, detail="Nama wilayah tidak ditemukan")
        # Fetch conditions at the tapped point itself. Do not turn a reverse-
        # geocoded locality name into a city-search query: OpenWeather's city
        # search may not recognize smaller localities even when geocoding does.
        data = await self._get("weather", lat=latitude, lon=longitude)
        weather = await self._weather_response(data, name)
        # Keep the reverse-geocoded locality label and exact tapped marker point.
        return weather.model_copy(
            update={"latitude": latitude, "longitude": longitude, "city": name}
        )

    async def forecast(self, city: str) -> tuple[list[HourlyForecastResponse], list[DailyForecastResponse]]:
        data = await self._get("forecast", q=city, cnt=40)
        entries = data.get("list", [])
        hourly: list[HourlyForecastResponse] = []
        daily_groups: dict[str, list[dict]] = {}
        for item in entries:
            dt = datetime.fromtimestamp(int(item["dt"]))
            weather = (item.get("weather") or [{}])[0]
            main = item.get("main") or {}
            hourly.append(HourlyForecastResponse(
                time=dt.strftime("%H:%M"),
                temperature=round(float(main.get("temp", 0))),
                condition=str(weather.get("description", "Tidak diketahui")).capitalize(),
                icon=str(weather.get("icon", "cloud")),
            ))
            daily_groups.setdefault(dt.date().isoformat(), []).append(item)

        daily: list[DailyForecastResponse] = []
        for group in list(daily_groups.values())[:5]:
            temps = [float((row.get("main") or {}).get("temp", 0)) for row in group]
            mid = group[len(group) // 2]
            weather = (mid.get("weather") or [{}])[0]
            date = datetime.fromtimestamp(int(mid["dt"]))
            daily.append(DailyForecastResponse(
                day_name=date.strftime("%A"),
                condition=str(weather.get("description", "Tidak diketahui")).capitalize(),
                min_temp=round(min(temps)),
                max_temp=round(max(temps)),
                icon=str(weather.get("icon", "cloud")),
            ))
        return hourly, daily
