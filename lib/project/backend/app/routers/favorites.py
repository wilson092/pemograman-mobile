from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import FavoriteCity
from app.schemas import FavoriteCityCreate, FavoriteCityResponse

router = APIRouter(prefix="/api/v1/favorites", tags=["favorites"])


@router.get("/{user_id}", response_model=list[FavoriteCityResponse])
def list_favorites(user_id: int, db: Session = Depends(get_db)) -> list[FavoriteCity]:
    return list(db.scalars(select(FavoriteCity).where(FavoriteCity.user_id == user_id).order_by(FavoriteCity.id)))


@router.post("", response_model=FavoriteCityResponse, status_code=201)
def add_favorite(payload: FavoriteCityCreate, db: Session = Depends(get_db)) -> FavoriteCity:
    exists = db.scalar(select(FavoriteCity).where(
        FavoriteCity.user_id == payload.user_id,
        FavoriteCity.city.ilike(payload.city),
    ))
    if exists:
        raise HTTPException(status_code=409, detail="Kota sudah ada di favorit")
    favorite = FavoriteCity(**payload.model_dump())
    db.add(favorite)
    db.commit()
    db.refresh(favorite)
    return favorite


@router.delete("/by-city", status_code=204)
def remove_favorite_by_city(
    user_id: int = Query(gt=0),
    city: str = Query(min_length=1, max_length=120),
    db: Session = Depends(get_db),
) -> None:
    favorite = db.scalar(select(FavoriteCity).where(
        FavoriteCity.user_id == user_id,
        FavoriteCity.city.ilike(city.strip()),
    ))
    if favorite is None:
        raise HTTPException(status_code=404, detail="Favorit tidak ditemukan")
    db.delete(favorite)
    db.commit()


@router.delete("/{favorite_id}", status_code=204)
def remove_favorite(favorite_id: int, db: Session = Depends(get_db)) -> None:
    favorite = db.get(FavoriteCity, favorite_id)
    if favorite is None:
        raise HTTPException(status_code=404, detail="Favorit tidak ditemukan")
    db.delete(favorite)
    db.commit()
