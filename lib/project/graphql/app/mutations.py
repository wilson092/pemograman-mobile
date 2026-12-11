import strawberry

from app.client import BackendApiClient
from app.types import AuthPayloadType, DeleteResultType, FavoriteCityType, TrackedCityType


@strawberry.type
class Mutation:
    @strawberry.mutation
    async def add_tracked_city(
        self,
        city: str,
        country_code: str = "ID",
        latitude: float = 0.0,
        longitude: float = 0.0,
        search_count: int = 1,
    ) -> TrackedCityType:
        data = await BackendApiClient().add_tracked_city(
            city=city,
            country_code=country_code,
            latitude=latitude,
            longitude=longitude,
            search_count=search_count,
        )
        return TrackedCityType.from_dict(data)

    @strawberry.mutation
    async def delete_tracked_city(self, city_id: int) -> DeleteResultType:
        await BackendApiClient().delete_tracked_city(city_id)
        return DeleteResultType(success=True, message=f"Kota terpantau #{city_id} berhasil dihapus")

    @strawberry.mutation
    async def add_favorite_city(
        self,
        user_id: int,
        city: str,
        country_code: str = "ID",
    ) -> FavoriteCityType:
        data = await BackendApiClient().add_favorite_city(
            user_id=user_id,
            city=city,
            country_code=country_code,
        )
        return FavoriteCityType.from_dict(data)

    @strawberry.mutation
    async def remove_favorite_city(self, user_id: int, city: str) -> DeleteResultType:
        await BackendApiClient().remove_favorite_city(user_id=user_id, city=city)
        return DeleteResultType(success=True, message=f"Kota favorit {city} berhasil dihapus")

    @strawberry.mutation
    async def login_with_google(self, id_token: str) -> AuthPayloadType:
        data = await BackendApiClient().login_with_google(id_token)
        return AuthPayloadType.from_dict(data)
