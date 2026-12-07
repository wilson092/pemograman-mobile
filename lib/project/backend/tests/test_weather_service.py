import pytest
from fastapi import HTTPException

from app.weather_service import OpenWeatherService


@pytest.mark.asyncio
async def test_current_without_api_key_returns_configuration_error():
    service = OpenWeatherService(api_key="")
    with pytest.raises(HTTPException) as error:
        await service.current("Jakarta")
    assert error.value.status_code == 503
