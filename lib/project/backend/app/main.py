from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import select, text
from sqlalchemy.orm import Session

from app.config import settings
from app.database import Base, engine
from app.routers import admin, auth, favorites, weather
from app.routers.auth import hash_password
from app.models import Role, User, WeatherRule
import app.models  # noqa: F401 - register ORM tables before create_all


@asynccontextmanager
async def lifespan(_: FastAPI):
    Base.metadata.create_all(bind=engine)
    with engine.begin() as conn:
        conn.execute(text("ALTER TABLE api_logs ADD COLUMN IF NOT EXISTS city VARCHAR(120)"))
        conn.execute(text("ALTER TABLE tracked_cities ADD COLUMN IF NOT EXISTS last_searched_by VARCHAR(255)"))
    with Session(engine) as session:
        if session.scalar(select(WeatherRule.id).limit(1)) is None:
            session.add_all([
                WeatherRule(name="Dingin", min_temperature=-100, max_temperature=20, level="low"),
                WeatherRule(name="Normal", min_temperature=20, max_temperature=30, level="moderate"),
                WeatherRule(name="Panas", min_temperature=30, max_temperature=100, level="high"),
            ])
        if session.scalar(select(Role.id).limit(1)) is None:
            session.add_all([
                Role(name="admin", description="Administrator sistem penuh", permissions="manage_users,manage_roles,manage_rules,manage_cities,view_logs"),
                Role(name="user", description="Pengguna aplikasi mobile", permissions="view_weather,manage_favorites"),
            ])
        if session.scalar(select(User.id).limit(1)) is None:
            session.add_all([
                User(name="Andi Pratama", email="andi@gmail.com", password_hash=hash_password("user123"), role="user", is_active=True),
                User(name="Dewi Lestari", email="dewi.l@gmail.com", password_hash=hash_password("user123"), role="user", is_active=True),
                User(name="Administrator", email="admin@weatherinsight.id", password_hash=hash_password("admin123"), role="admin", is_active=True),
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
app.include_router(auth.router)
app.include_router(auth.root_auth_router)
app.include_router(weather.router)
app.include_router(favorites.router)
app.include_router(admin.router)


@app.get("/health", tags=["health"])
def health() -> dict[str, str]:
    return {"status": "ok", "service": "weatherinsight-api"}
