import strawberry


@strawberry.type
class WeatherType:
    city: str
    country_code: str
    temperature: float
    condition: str
    humidity: int
    pressure: int
    wind_speed: float
    latitude: float
    longitude: float
    aqi: int | None
    aqi_category: str
    critical_parameter: str
    aqi_details: str

    @classmethod
    def from_dict(cls, data: dict) -> "WeatherType":
        return cls(
            city=data["city"],
            country_code=data.get("country_code", "ID"),
            temperature=float(data["temperature"]),
            condition=data["condition"],
            humidity=int(data["humidity"]),
            pressure=int(data["pressure"]),
            wind_speed=float(data["wind_speed"]),
            latitude=float(data["latitude"]),
            longitude=float(data["longitude"]),
            aqi=data.get("aqi"),
            aqi_category=data.get("aqi_category", "Tidak tersedia"),
            critical_parameter=data.get("critical_parameter", "PM2.5"),
            aqi_details=data.get("aqi_details", ""),
        )


@strawberry.type
class HourlyForecastType:
    time: str
    temperature: int
    condition: str
    icon: str

    @classmethod
    def from_dict(cls, data: dict) -> "HourlyForecastType":
        return cls(
            time=data["time"],
            temperature=int(data["temperature"]),
            condition=data["condition"],
            icon=data.get("icon", "cloud"),
        )


@strawberry.type
class DailyForecastType:
    day_name: str
    condition: str
    min_temp: int
    max_temp: int
    icon: str

    @classmethod
    def from_dict(cls, data: dict) -> "DailyForecastType":
        return cls(
            day_name=data["day_name"],
            condition=data["condition"],
            min_temp=int(data["min_temp"]),
            max_temp=int(data["max_temp"]),
            icon=data.get("icon", "cloud"),
        )


@strawberry.type
class ForecastType:
    hourly: list[HourlyForecastType]
    daily: list[DailyForecastType]

    @classmethod
    def from_dict(cls, data: dict) -> "ForecastType":
        return cls(
            hourly=[HourlyForecastType.from_dict(item) for item in data.get("hourly", [])],
            daily=[DailyForecastType.from_dict(item) for item in data.get("daily", [])],
        )


@strawberry.type
class CityDashboardType:
    weather: WeatherType
    forecast: ForecastType


@strawberry.type
class TrackedCityType:
    id: int
    city: str
    country_code: str
    latitude: float
    longitude: float
    search_count: int
    last_searched_by: str | None
    last_searched_at: str | None

    @classmethod
    def from_dict(cls, data: dict) -> "TrackedCityType":
        last_searched = data.get("last_searched_at")
        return cls(
            id=int(data["id"]),
            city=data["city"],
            country_code=data.get("country_code", "ID"),
            latitude=float(data.get("latitude", 0.0)),
            longitude=float(data.get("longitude", 0.0)),
            search_count=int(data.get("search_count", 1)),
            last_searched_by=data.get("last_searched_by"),
            last_searched_at=str(last_searched) if last_searched is not None else None,
        )


@strawberry.type
class FavoriteCityType:
    id: int
    user_id: int
    city: str
    country_code: str

    @classmethod
    def from_dict(cls, data: dict) -> "FavoriteCityType":
        return cls(
            id=int(data["id"]),
            user_id=int(data["user_id"]),
            city=data["city"],
            country_code=data.get("country_code", "ID"),
        )


@strawberry.type
class DeleteResultType:
    success: bool
    message: str


@strawberry.type
class AuthUserType:
    id: int
    name: str
    email: str
    role: str
    is_active: bool


@strawberry.type
class AuthPayloadType:
    access_token: str
    token_type: str
    user: AuthUserType

    @classmethod
    def from_dict(cls, data: dict) -> "AuthPayloadType":
        return cls(
            access_token=data["access_token"],
            token_type=data.get("token_type", "bearer"),
            user=AuthUserType(
                id=int(data["id"]),
                name=data["name"],
                email=data["email"],
                role=data.get("role", "user"),
                is_active=bool(data.get("is_active", True)),
            ),
        )
