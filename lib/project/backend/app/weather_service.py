from datetime import datetime, timedelta, timezone
import json
import time

import httpx
from fastapi import HTTPException
from sqlalchemy import select

from app.config import settings
from app.database import SessionLocal
from app.models import ActivityLog, ApiLog, TrackedCity, WeatherCache
from app.schemas import DailyForecastResponse, HourlyForecastResponse, WeatherResponse

_CACHE_TTL_MINUTES = 10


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


def _record_api_log(
    provider: str,
    endpoint: str,
    status_code: int,
    latency_ms: int,
    city: str | None = None,
) -> None:
    """Persist an external API call log without interrupting weather responses."""
    try:
        clean_city = city.strip()[:120] if city and city.strip() else None
        formatted_endpoint = f"{endpoint}?city={clean_city}" if clean_city else endpoint
        with SessionLocal() as db:
            db.add(
                ApiLog(
                    provider=provider,
                    endpoint=formatted_endpoint[:255],
                    city=clean_city,
                    status_code=status_code,
                    latency_ms=max(0, latency_ms),
                )
            )
            db.commit()
    except Exception:
        pass


def _build_cache_key(endpoint: str, params: dict[str, object]) -> str:
    normalized = "&".join(f"{k}={str(v).strip().lower()}" for k, v in sorted(params.items()))
    return f"{endpoint}:{normalized}"[:255]


def _get_cached_payload(cache_key: str) -> dict | None:
    try:
        now = datetime.now(timezone.utc)
        with SessionLocal() as db:
            row = db.scalar(select(WeatherCache).where(WeatherCache.cache_key == cache_key))
            if row is None:
                return None
            expires_at = row.expires_at if row.expires_at.tzinfo else row.expires_at.replace(tzinfo=timezone.utc)
            if expires_at <= now:
                db.delete(row)
                db.commit()
                return None
            return json.loads(row.payload_json)
    except Exception:
        return None


def _save_cached_payload(cache_key: str, payload: dict) -> None:
    try:
        now = datetime.now(timezone.utc)
        expires_at = now + timedelta(minutes=_CACHE_TTL_MINUTES)
        serialized = json.dumps(payload)
        with SessionLocal() as db:
            row = db.scalar(select(WeatherCache).where(WeatherCache.cache_key == cache_key))
            if row is None:
                db.add(WeatherCache(cache_key=cache_key, payload_json=serialized, expires_at=expires_at))
            else:
                row.payload_json = serialized
                row.expires_at = expires_at
            db.commit()
    except Exception:
        pass


def _record_tracked_city(
    city: str,
    country_code: str,
    latitude: float,
    longitude: float,
    searched_by: str = "Guest",
) -> None:
    """Record or increment a user-searched city in tracked_cities."""
    clean_city = city.strip()
    if not clean_city:
        return
    try:
        with SessionLocal() as db:
            row = db.scalar(select(TrackedCity).where(TrackedCity.city.ilike(clean_city)))
            if row is None:
                db.add(
                    TrackedCity(
                        city=clean_city,
                        country_code=(country_code or "ID")[:2].upper(),
                        latitude=latitude,
                        longitude=longitude,
                        search_count=1,
                        last_searched_by=searched_by[:255],
                    )
                )
            else:
                row.search_count = (row.search_count or 0) + 1
                row.country_code = (country_code or row.country_code or "ID")[:2].upper()
                row.latitude = latitude
                row.longitude = longitude
                row.last_searched_by = searched_by[:255]
                row.last_searched_at = datetime.now(timezone.utc)
            db.commit()
    except Exception:
        pass


def _record_city_search_activity(city: str, country_code: str, actor_email: str = "Guest") -> None:
    """Record CITY_SEARCH in activity_logs for every user/guest weather search."""
    clean_city = city.strip()
    if not clean_city:
        return
    try:
        with SessionLocal() as db:
            db.add(
                ActivityLog(
                    action_code="CITY_SEARCH",
                    message=f"Mencari cuaca kota: {clean_city} ({(country_code or 'ID').upper()})",
                    actor_email=(actor_email or "Guest")[:255],
                )
            )
            db.commit()
    except Exception:
        pass


class OpenWeatherService:
    def __init__(self, api_key: str | None = None, client: httpx.AsyncClient | None = None):
        self.api_key = api_key if api_key is not None else settings.openweather_api_key
        self.client = client

    async def _get(self, endpoint: str, city_label: str | None = None, **params: object) -> dict:
        cache_key = _build_cache_key(endpoint, params)
        cached = _get_cached_payload(cache_key)
        if cached is not None:
            return cached

        if not self.api_key:
            raise HTTPException(status_code=503, detail="OPENWEATHER_API_KEY belum dikonfigurasi")
        query = {"appid": self.api_key, "units": "metric", "lang": "id", **params}
        started = time.perf_counter()
        status_code = 502
        try:
            if self.client:
                response = await self.client.get(f"{settings.openweather_base_url}/{endpoint}", params=query)
            else:
                async with httpx.AsyncClient(timeout=10) as client:
                    response = await client.get(f"{settings.openweather_base_url}/{endpoint}", params=query)
            status_code = response.status_code
            if response.status_code == 404:
                raise HTTPException(status_code=404, detail="Kota tidak ditemukan di OpenWeather")
            response.raise_for_status()
            payload = response.json()
            _save_cached_payload(cache_key, payload)
            return payload
        except httpx.HTTPStatusError as error:
            status_code = error.response.status_code
            if error.response.status_code == 401:
                raise HTTPException(status_code=502, detail="API key OpenWeather tidak valid") from error
            raise HTTPException(status_code=502, detail="Layanan OpenWeather sedang bermasalah") from error
        except httpx.RequestError as error:
            status_code = 503
            raise HTTPException(status_code=502, detail="Tidak dapat menghubungi layanan OpenWeather") from error
        finally:
            latency_ms = int((time.perf_counter() - started) * 1000)
            _record_api_log("openweather", f"/{endpoint}", status_code, latency_ms, city=city_label)

    async def current(self, city: str, actor_email: str = "Guest") -> WeatherResponse:
        data = await self._get("weather", city_label=city, q=city)
        weather = await self._weather_response(data, city)
        _record_tracked_city(weather.city, weather.country_code, weather.latitude, weather.longitude, searched_by=actor_email)
        _record_city_search_activity(weather.city, weather.country_code, actor_email=actor_email)
        return weather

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
                "air_pollution",
                city_label=data.get("name", fallback_city),
                lat=coords["lat"],
                lon=coords["lon"],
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

    async def current_near_coordinates(
        self,
        latitude: float,
        longitude: float,
        actor_email: str = "Guest",
    ) -> WeatherResponse:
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
        data = await self._get("weather", city_label=name, lat=latitude, lon=longitude)
        weather = await self._weather_response(data, name)
        _record_tracked_city(name, weather.country_code, latitude, longitude, searched_by=actor_email)
        _record_city_search_activity(name, weather.country_code, actor_email=actor_email)
        # Keep the reverse-geocoded locality label and exact tapped marker point.
        return weather.model_copy(
            update={"latitude": latitude, "longitude": longitude, "city": name}
        )

    async def forecast(self, city: str) -> tuple[list[HourlyForecastResponse], list[DailyForecastResponse]]:
        data = await self._get("forecast", city_label=city, q=city, cnt=40)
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