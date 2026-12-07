from pydantic import BaseModel, ConfigDict, Field


class WeatherResponse(BaseModel):
    city: str
    country_code: str = "ID"
    temperature: float
    condition: str
    humidity: int
    pressure: int
    wind_speed: float
    latitude: float
    longitude: float
    aqi: int | None = None
    aqi_category: str = "Tidak tersedia"
    critical_parameter: str = "PM2.5"
    aqi_details: str = ""


class HourlyForecastResponse(BaseModel):
    time: str
    temperature: int
    condition: str
    icon: str = "cloud"


class DailyForecastResponse(BaseModel):
    day_name: str
    condition: str
    min_temp: int
    max_temp: int
    icon: str = "cloud"


class FavoriteCityCreate(BaseModel):
    user_id: int = Field(gt=0)
    city: str = Field(min_length=1, max_length=120)
    country_code: str = Field(default="ID", min_length=2, max_length=2)


class FavoriteCityResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    user_id: int
    city: str
    country_code: str
