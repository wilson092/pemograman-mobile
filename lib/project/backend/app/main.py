from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.config import settings
from app.database import Base, engine
from app.routers import admin, favorites, weather
from app.models import WeatherRule
import app.models  # noqa: F401 - register ORM tables before create_all


@asynccontextmanager
async def lifespan(_: FastAPI):
    Base.metadata.create_all(bind=engine)
    with Session(engine) as session:
        if session.scalar(select(WeatherRule.id).limit(1)) is None:
            session.add_all([
                WeatherRule(name="Dingin", min_temperature=-100, max_temperature=20, level="low"),
                WeatherRule(name="Normal", min_temperature=20, max_temperature=30, level="moderate"),
                WeatherRule(name="Panas", min_temperature=30, max_temperature=100, level="high"),
            ])
            session.commit()
    yield


app = FastAPI(title=settings.app_name, version="0.1.0", lifespan=lifespan)
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.allowed_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)
app.include_router(weather.router)
app.include_router(favorites.router)
app.include_router(admin.router)


@app.get("/health", tags=["health"])
def health() -> dict[str, str]:
    return {"status": "ok", "service": "weatherinsight-api"}
