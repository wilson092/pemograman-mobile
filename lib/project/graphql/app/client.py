import httpx

from app.config import settings


class BackendApiError(RuntimeError):
    """Raised when the internal FastAPI backend returns an error response."""


class BackendApiClient:
    def __init__(self, base_url: str | None = None, authorization: str | None = None):
        self.base_url = (base_url or settings.backend_base_url).rstrip("/")
        self.authorization = authorization

    async def request(
        self,
        method: str,
        path: str,
        *,
        params: dict | None = None,
        json: dict | None = None,
    ) -> dict | list | None:
        headers = {}
        if self.authorization:
            headers["Authorization"] = self.authorization
        async with httpx.AsyncClient(base_url=self.base_url, timeout=12.0) as client:
            response = await client.request(method, path, params=params, json=json, headers=headers)

        if response.status_code >= 400:
            detail = f"Backend API error ({response.status_code})"
            try:
                body = response.json()
                if isinstance(body, dict) and isinstance(body.get("detail"), str):
                    detail = body["detail"]
            except ValueError:
                pass
            raise BackendApiError(detail)

        if response.status_code == 204 or not response.content:
            return None
        return response.json()

    async def get_weather(self, city: str) -> dict:
        data = await self.request("GET", "/api/v1/weather/current", params={"city": city})
        assert isinstance(data, dict)
        return data

    async def get_weather_by_coordinates(self, latitude: float, longitude: float) -> dict:
        data = await self.request(
            "GET",
            "/api/v1/weather/current/near",
            params={"lat": latitude, "lon": longitude},
        )
        assert isinstance(data, dict)
        return data

    async def get_forecast(self, city: str) -> dict:
        data = await self.request("GET", "/api/v1/weather/forecast", params={"city": city})
        assert isinstance(data, dict)
        return data

    async def list_tracked_cities(self) -> list[dict]:
        data = await self.request("GET", "/api/v1/weather/tracked-cities")
        return data if isinstance(data, list) else []

    async def add_tracked_city(
        self,
        city: str,
        country_code: str,
        latitude: float,
        longitude: float,
        search_count: int,
    ) -> dict:
        data = await self.request(
            "POST",
            "/api/v1/admin/tracked-cities",
            json={
                "city": city,
                "country_code": country_code,
                "latitude": latitude,
                "longitude": longitude,
                "search_count": search_count,
            },
        )
        assert isinstance(data, dict)
        return data

    async def delete_tracked_city(self, city_id: int) -> None:
        await self.request("DELETE", f"/api/v1/admin/tracked-cities/{city_id}")

    async def add_favorite_city(self, user_id: int, city: str, country_code: str) -> dict:
        data = await self.request(
            "POST",
            "/api/v1/favorites",
            json={
                "user_id": user_id,
                "city": city,
                "country_code": country_code,
            },
        )
        assert isinstance(data, dict)
        return data

    async def remove_favorite_city(self, user_id: int, city: str) -> None:
        await self.request(
            "DELETE",
            "/api/v1/favorites/by-city",
            params={"user_id": user_id, "city": city},
        )

    async def login_with_google(self, id_token: str) -> dict:
        data = await self.request(
            "POST",
            "/auth/google",
            json={"id_token": id_token},
        )
        assert isinstance(data, dict)
        return data
