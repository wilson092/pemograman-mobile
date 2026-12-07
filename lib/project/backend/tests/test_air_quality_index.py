import httpx
import pytest

from app.weather_service import OpenWeatherService, get_critical_pollutant


@pytest.mark.parametrize(
    ("index", "category"),
    [(1, "Baik"), (2, "Cukup"), (3, "Sedang"), (4, "Buruk"), (5, "Sangat Buruk")],
)
@pytest.mark.asyncio
async def test_current_returns_openweather_aqi_and_indonesian_category(index, category):
    def handler(request: httpx.Request) -> httpx.Response:
        if request.url.path.endswith("/weather"):
            return httpx.Response(200, json={
                "name": "Jakarta", "coord": {"lat": -6.2, "lon": 106.8},
                "main": {"temp": 30, "humidity": 70, "pressure": 1010},
                "wind": {"speed": 2}, "weather": [{"description": "cerah"}],
                "sys": {"country": "ID"},
            })
        return httpx.Response(200, json={"list": [{
            "main": {"aqi": index},
            "components": {"pm2_5": 35, "pm10": 30},
        }]})

    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as client:
        result = await OpenWeatherService(api_key="test-key", client=client).current("Jakarta")

    assert result.aqi == index
    assert result.aqi_category == category
    assert result.critical_parameter == "PM2.5"


def test_critical_pollutant_is_only_a_display_detail():
    assert get_critical_pollutant({"pm2_5": 35, "pm10": 30}) == (
        "PM2.5", "PM2.5 (35 µg/m³)"
    )
    assert get_critical_pollutant({}) == ("Tidak tersedia", "")


@pytest.mark.asyncio
async def test_current_preserves_weather_when_openweather_aqi_is_missing():
    def handler(request: httpx.Request) -> httpx.Response:
        if request.url.path.endswith("/weather"):
            return httpx.Response(200, json={
                "name": "Jakarta", "coord": {"lat": -6.2, "lon": 106.8},
                "main": {"temp": 30}, "wind": {}, "weather": [{}],
            })
        return httpx.Response(200, json={"list": [{"main": {}, "components": {}}]})

    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as client:
        result = await OpenWeatherService(api_key="test-key", client=client).current("Jakarta")

    assert result.aqi is None
    assert result.aqi_category == "Tidak tersedia"


@pytest.mark.asyncio
async def test_weather_near_uses_tapped_coordinates_for_weather_and_locality_for_label():
    requests = []

    def handler(request: httpx.Request) -> httpx.Response:
        requests.append(request)
        if request.url.path.endswith("/reverse"):
            return httpx.Response(200, json=[{
                "name": "Balaraja",
                "local_names": {"id": "Balaraja"},
                "country": "ID",
                "lat": -6.13,
                "lon": 106.58,
            }])
        if request.url.path.endswith("/weather"):
            return httpx.Response(200, json={
                "name": "Tangerang",
                "coord": {"lat": -6.14, "lon": 106.57},
                "main": {"temp": 29, "humidity": 75, "pressure": 1010},
                "wind": {"speed": 2.4},
                "weather": [{"description": "berawan"}],
                "sys": {"country": "ID"},
            })
        return httpx.Response(200, json={"list": []})

    async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as client:
        result = await OpenWeatherService(api_key="test-key", client=client).current_near_coordinates(
            -6.135, 106.575
        )

    assert result.city == "Balaraja"
    assert result.temperature == 29
    assert result.latitude == -6.135
    assert result.longitude == 106.575
    reverse_request = next(request for request in requests if request.url.path.endswith("/reverse"))
    weather_request = next(request for request in requests if request.url.path.endswith("/weather"))
    assert reverse_request.url.params["lat"] == "-6.135"
    assert reverse_request.url.params["lon"] == "106.575"
    assert weather_request.url.params["lat"] == "-6.135"
    assert weather_request.url.params["lon"] == "106.575"
    assert "q" not in weather_request.url.params