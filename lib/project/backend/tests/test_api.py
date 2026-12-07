from fastapi.testclient import TestClient

from app.main import app


def test_health_endpoint():
    with TestClient(app) as client:
        response = client.get("/health")
    assert response.status_code == 200
    assert response.json() == {"status": "ok", "service": "weatherinsight-api"}


def test_weather_without_key_is_service_unavailable(monkeypatch):
    from app.weather_service import OpenWeatherService

    async def missing_key(self, city):
        from fastapi import HTTPException
        raise HTTPException(status_code=503, detail="OPENWEATHER_API_KEY belum dikonfigurasi")

    monkeypatch.setattr(OpenWeatherService, "current", missing_key)
    with TestClient(app) as client:
        response = client.get("/api/v1/weather/current", params={"city": "Jakarta"})
    assert response.status_code == 503


def test_admin_weather_rule_rejects_invalid_temperature_range():
    with TestClient(app) as client:
        response = client.put("/api/v1/admin/weather-rules/1", json={
            "min_temperature": 30,
            "max_temperature": 20,
            "level": "hot",
        })
    assert response.status_code == 422