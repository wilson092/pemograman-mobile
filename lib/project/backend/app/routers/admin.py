from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException, Response, status
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import ActivityLog, ApiLog, Role, TrackedCity, User, WeatherCache, WeatherRule
from app.routers.auth import hash_password as _hash_password

router = APIRouter(prefix="/api/v1/admin", tags=["admin"])


def _log_activity(db: Session, action_code: str, message: str, actor_email: str | None = "admin@weatherinsight.local") -> None:
    db.add(ActivityLog(action_code=action_code, message=message[:500], actor_email=actor_email))


def _serialize_user(user: User) -> dict:
    return {
        "id": user.id,
        "name": user.name,
        "email": user.email,
        "role": user.role,
        "is_active": user.is_active,
        "created_at": user.created_at,
    }


def _serialize_rule(rule: WeatherRule) -> dict:
    return {
        "id": rule.id,
        "name": rule.name,
        "min_temperature": rule.min_temperature,
        "max_temperature": rule.max_temperature,
        "level": rule.level,
    }


def _serialize_activity_log(row: ActivityLog) -> dict:
    return {
        "id": row.id,
        "action_code": row.action_code,
        "message": row.message,
        "actor_email": row.actor_email,
        "created_at": row.created_at,
    }


def _serialize_api_log(row: ApiLog) -> dict:
    return {
        "id": row.id,
        "provider": row.provider,
        "endpoint": row.endpoint,
        "city": row.city,
        "status_code": row.status_code,
        "latency_ms": row.latency_ms,
        "created_at": row.created_at,
    }


# ---------------------------------------------------------------------------
# Users
# ---------------------------------------------------------------------------


class UserCreate(BaseModel):
    name: str = Field(min_length=1, max_length=120)
    email: str = Field(min_length=3, max_length=255)
    password: str = Field(min_length=6, max_length=128)
    role: str = Field(default="user", min_length=1, max_length=20)
    is_active: bool = True


class UserUpdate(BaseModel):
    name: str = Field(min_length=1, max_length=120)
    email: str = Field(min_length=3, max_length=255)
    password: str | None = Field(default=None, max_length=128)
    role: str = Field(default="user", min_length=1, max_length=20)
    is_active: bool = True


@router.get("/users")
def list_users(db: Session = Depends(get_db)) -> list[dict]:
    users = db.scalars(select(User).order_by(User.id)).all()
    return [_serialize_user(u) for u in users]


@router.post("/users", status_code=status.HTTP_201_CREATED)
def create_user(payload: UserCreate, db: Session = Depends(get_db)) -> dict:
    normalized_email = payload.email.strip().lower()
    existing = db.scalar(select(User).where(User.email == normalized_email))
    if existing is not None:
        raise HTTPException(status_code=409, detail="Email sudah terdaftar")

    user = User(
        name=payload.name.strip(),
        email=normalized_email,
        password_hash=_hash_password(payload.password),
        role=payload.role.strip().lower(),
        is_active=payload.is_active,
    )
    db.add(user)
    _log_activity(db, "USER_CREATED", f"Menambahkan pengguna {user.email} dengan role {user.role}")
    db.commit()
    db.refresh(user)
    return _serialize_user(user)


@router.put("/users/{user_id}")
def update_user(user_id: int, payload: UserUpdate, db: Session = Depends(get_db)) -> dict:
    user = db.get(User, user_id)
    if user is None:
        raise HTTPException(status_code=404, detail="Pengguna tidak ditemukan")

    normalized_email = payload.email.strip().lower()
    duplicate = db.scalar(select(User).where(User.email == normalized_email, User.id != user_id))
    if duplicate is not None:
        raise HTTPException(status_code=409, detail="Email sudah digunakan pengguna lain")

    user.name = payload.name.strip()
    user.email = normalized_email
    user.role = payload.role.strip().lower()
    user.is_active = payload.is_active
    if payload.password and payload.password.strip():
        if len(payload.password.strip()) < 6:
            raise HTTPException(status_code=422, detail="Password minimal 6 karakter")
        user.password_hash = _hash_password(payload.password.strip())

    _log_activity(db, "USER_UPDATED", f"Memperbarui pengguna {user.email} (role={user.role}, active={user.is_active})")
    db.commit()
    db.refresh(user)
    return _serialize_user(user)


@router.delete("/users/{user_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_user(user_id: int, db: Session = Depends(get_db)) -> Response:
    user = db.get(User, user_id)
    if user is None:
        raise HTTPException(status_code=404, detail="Pengguna tidak ditemukan")

    email = user.email
    db.delete(user)
    _log_activity(db, "USER_DELETED", f"Menghapus pengguna {email}")
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


# ---------------------------------------------------------------------------
# Weather Rules
# ---------------------------------------------------------------------------


@router.get("/weather-rules")
def list_weather_rules(db: Session = Depends(get_db)) -> list[dict]:
    rows = db.scalars(select(WeatherRule).order_by(WeatherRule.id)).all()
    return [_serialize_rule(r) for r in rows]


class WeatherRuleCreate(BaseModel):
    name: str = Field(min_length=1, max_length=40)
    min_temperature: float
    max_temperature: float
    level: str = Field(min_length=1, max_length=20)


class WeatherRuleUpdate(BaseModel):
    name: str | None = Field(default=None, min_length=1, max_length=40)
    min_temperature: float
    max_temperature: float
    level: str = Field(min_length=1, max_length=20)
    sync_adjacent: bool = True


def _sync_adjacent_rules(db: Session, updated_rule: WeatherRule) -> None:
    """Keep low/moderate/high temperature boundaries contiguous for mobile RiskRuleHelper."""
    rules_by_level = {
        r.level.lower(): r
        for r in db.scalars(select(WeatherRule)).all()
        if r.id != updated_rule.id
    }
    level = updated_rule.level.lower()
    if level == "low" and "moderate" in rules_by_level:
        med = rules_by_level["moderate"]
        if updated_rule.max_temperature < med.max_temperature:
            med.min_temperature = updated_rule.max_temperature
    elif level == "moderate":
        if "low" in rules_by_level and rules_by_level["low"].min_temperature < updated_rule.min_temperature:
            rules_by_level["low"].max_temperature = updated_rule.min_temperature
        if "high" in rules_by_level and updated_rule.max_temperature < rules_by_level["high"].max_temperature:
            rules_by_level["high"].min_temperature = updated_rule.max_temperature
    elif level == "high" and "moderate" in rules_by_level:
        med = rules_by_level["moderate"]
        if med.min_temperature < updated_rule.min_temperature:
            med.max_temperature = updated_rule.min_temperature


@router.post("/weather-rules", status_code=status.HTTP_201_CREATED)
def create_weather_rule(payload: WeatherRuleCreate, db: Session = Depends(get_db)) -> dict:
    if payload.min_temperature >= payload.max_temperature:
        raise HTTPException(status_code=422, detail="min_temperature must be lower than max_temperature")

    name = payload.name.strip()
    if db.scalar(select(WeatherRule).where(WeatherRule.name == name)) is not None:
        raise HTTPException(status_code=409, detail="Nama aturan cuaca sudah ada")

    rule = WeatherRule(
        name=name,
        min_temperature=payload.min_temperature,
        max_temperature=payload.max_temperature,
        level=payload.level.strip().lower(),
    )
    db.add(rule)
    _log_activity(db, "WEATHER_RULE_CREATED", f"Menambahkan aturan {rule.name} ({rule.min_temperature}..{rule.max_temperature}°C)")
    db.commit()
    db.refresh(rule)
    return _serialize_rule(rule)


@router.put("/weather-rules/{rule_id}")
def update_weather_rule(rule_id: int, payload: WeatherRuleUpdate, db: Session = Depends(get_db)) -> dict:
    if payload.min_temperature >= payload.max_temperature:
        raise HTTPException(status_code=422, detail="min_temperature must be lower than max_temperature")

    rule = db.get(WeatherRule, rule_id)
    if rule is None:
        raise HTTPException(status_code=404, detail="Weather rule not found")

    if payload.name is not None:
        new_name = payload.name.strip()
        duplicate = db.scalar(select(WeatherRule).where(WeatherRule.name == new_name, WeatherRule.id != rule_id))
        if duplicate is not None:
            raise HTTPException(status_code=409, detail="Nama aturan cuaca sudah digunakan")
        rule.name = new_name

    rule.min_temperature = payload.min_temperature
    rule.max_temperature = payload.max_temperature
    rule.level = payload.level.strip().lower()

    if payload.sync_adjacent:
        _sync_adjacent_rules(db, rule)

    _log_activity(
        db,
        "WEATHER_RULE_UPDATED",
        f"Memperbarui aturan {rule.name} ({rule.level}): {rule.min_temperature}..{rule.max_temperature}°C",
    )
    db.commit()
    db.refresh(rule)
    return _serialize_rule(rule)


@router.delete("/weather-rules/{rule_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_weather_rule(rule_id: int, db: Session = Depends(get_db)) -> Response:
    rule = db.get(WeatherRule, rule_id)
    if rule is None:
        raise HTTPException(status_code=404, detail="Weather rule not found")

    rule_name = rule.name
    db.delete(rule)
    _log_activity(db, "WEATHER_RULE_DELETED", f"Menghapus aturan cuaca {rule_name}")
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


# ---------------------------------------------------------------------------
# Activity Logs
# ---------------------------------------------------------------------------


class ActivityLogPayload(BaseModel):
    action_code: str = Field(min_length=1, max_length=80)
    message: str = Field(min_length=1, max_length=500)
    actor_email: str | None = Field(default=None, max_length=255)


@router.get("/activity-logs")
def list_activity_logs(db: Session = Depends(get_db)) -> list[dict]:
    rows = db.scalars(select(ActivityLog).order_by(ActivityLog.created_at.desc()).limit(100)).all()
    return [_serialize_activity_log(r) for r in rows]


@router.post("/activity-logs", status_code=status.HTTP_201_CREATED)
def create_activity_log(payload: ActivityLogPayload, db: Session = Depends(get_db)) -> dict:
    row = ActivityLog(
        action_code=payload.action_code.strip().upper(),
        message=payload.message.strip(),
        actor_email=payload.actor_email.strip() if payload.actor_email and payload.actor_email.strip() else None,
    )
    db.add(row)
    db.commit()
    db.refresh(row)
    return _serialize_activity_log(row)


@router.put("/activity-logs/{log_id}")
def update_activity_log(log_id: int, payload: ActivityLogPayload, db: Session = Depends(get_db)) -> dict:
    row = db.get(ActivityLog, log_id)
    if row is None:
        raise HTTPException(status_code=404, detail="Activity log not found")

    row.action_code = payload.action_code.strip().upper()
    row.message = payload.message.strip()
    row.actor_email = payload.actor_email.strip() if payload.actor_email and payload.actor_email.strip() else None
    db.commit()
    db.refresh(row)
    return _serialize_activity_log(row)


@router.delete("/activity-logs/{log_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_activity_log(log_id: int, db: Session = Depends(get_db)) -> Response:
    row = db.get(ActivityLog, log_id)
    if row is None:
        raise HTTPException(status_code=404, detail="Activity log not found")

    db.delete(row)
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


# ---------------------------------------------------------------------------
# API Logs
# ---------------------------------------------------------------------------


class ApiLogPayload(BaseModel):
    provider: str = Field(min_length=1, max_length=60)
    endpoint: str = Field(min_length=1, max_length=255)
    city: str | None = Field(default=None, max_length=120)
    status_code: int = Field(ge=100, le=599)
    latency_ms: int = Field(ge=0)


@router.get("/api-logs")
def list_api_logs(db: Session = Depends(get_db)) -> list[dict]:
    rows = db.scalars(select(ApiLog).order_by(ApiLog.created_at.desc()).limit(100)).all()
    return [_serialize_api_log(r) for r in rows]


@router.post("/api-logs", status_code=status.HTTP_201_CREATED)
def create_api_log(payload: ApiLogPayload, db: Session = Depends(get_db)) -> dict:
    row = ApiLog(
        provider=payload.provider.strip(),
        endpoint=payload.endpoint.strip(),
        city=payload.city.strip() if payload.city and payload.city.strip() else None,
        status_code=payload.status_code,
        latency_ms=payload.latency_ms,
    )
    db.add(row)
    _log_activity(db, "API_LOG_CREATED", f"Menambahkan API log {row.provider} {row.endpoint} ({row.status_code})")
    db.commit()
    db.refresh(row)
    return _serialize_api_log(row)


@router.put("/api-logs/{log_id}")
def update_api_log(log_id: int, payload: ApiLogPayload, db: Session = Depends(get_db)) -> dict:
    row = db.get(ApiLog, log_id)
    if row is None:
        raise HTTPException(status_code=404, detail="API log not found")

    row.provider = payload.provider.strip()
    row.endpoint = payload.endpoint.strip()
    row.city = payload.city.strip() if payload.city and payload.city.strip() else None
    row.status_code = payload.status_code
    row.latency_ms = payload.latency_ms
    _log_activity(db, "API_LOG_UPDATED", f"Memperbarui API log #{row.id} ({row.provider} {row.endpoint})")
    db.commit()
    db.refresh(row)
    return _serialize_api_log(row)


@router.delete("/api-logs/{log_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_api_log(log_id: int, db: Session = Depends(get_db)) -> Response:
    row = db.get(ApiLog, log_id)
    if row is None:
        raise HTTPException(status_code=404, detail="API log not found")

    db.delete(row)
    _log_activity(db, "API_LOG_DELETED", f"Menghapus API log #{log_id}")
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


# ---------------------------------------------------------------------------
# Roles
# ---------------------------------------------------------------------------


def _serialize_role(role: Role) -> dict:
    return {
        "id": role.id,
        "name": role.name,
        "description": role.description,
        "permissions": role.permissions,
        "created_at": role.created_at,
    }


class RolePayload(BaseModel):
    name: str = Field(min_length=1, max_length=40)
    description: str = Field(default="", max_length=255)
    permissions: str = Field(default="", max_length=500)


@router.get("/roles")
def list_roles(db: Session = Depends(get_db)) -> list[dict]:
    rows = db.scalars(select(Role).order_by(Role.id)).all()
    return [_serialize_role(r) for r in rows]


@router.post("/roles", status_code=status.HTTP_201_CREATED)
def create_role(payload: RolePayload, db: Session = Depends(get_db)) -> dict:
    name = payload.name.strip().lower()
    if db.scalar(select(Role).where(Role.name == name)) is not None:
        raise HTTPException(status_code=409, detail="Nama peran sudah ada")
    role = Role(name=name, description=payload.description.strip(), permissions=payload.permissions.strip())
    db.add(role)
    _log_activity(db, "ROLE_CREATED", f"Menambahkan peran {role.name}")
    db.commit()
    db.refresh(role)
    return _serialize_role(role)


@router.put("/roles/{role_id}")
def update_role(role_id: int, payload: RolePayload, db: Session = Depends(get_db)) -> dict:
    role = db.get(Role, role_id)
    if role is None:
        raise HTTPException(status_code=404, detail="Peran tidak ditemukan")
    name = payload.name.strip().lower()
    duplicate = db.scalar(select(Role).where(Role.name == name, Role.id != role_id))
    if duplicate is not None:
        raise HTTPException(status_code=409, detail="Nama peran sudah digunakan")
    role.name = name
    role.description = payload.description.strip()
    role.permissions = payload.permissions.strip()
    _log_activity(db, "ROLE_UPDATED", f"Memperbarui peran {role.name}")
    db.commit()
    db.refresh(role)
    return _serialize_role(role)


@router.delete("/roles/{role_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_role(role_id: int, db: Session = Depends(get_db)) -> Response:
    role = db.get(Role, role_id)
    if role is None:
        raise HTTPException(status_code=404, detail="Peran tidak ditemukan")
    name = role.name
    db.delete(role)
    _log_activity(db, "ROLE_DELETED", f"Menghapus peran {name}")
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


# ---------------------------------------------------------------------------
# Tracked Cities
# ---------------------------------------------------------------------------


def _serialize_tracked_city(row: TrackedCity) -> dict:
    return {
        "id": row.id,
        "city": row.city,
        "country_code": row.country_code,
        "latitude": row.latitude,
        "longitude": row.longitude,
        "search_count": row.search_count,
        "last_searched_by": row.last_searched_by,
        "last_searched_at": row.last_searched_at,
    }


class TrackedCityPayload(BaseModel):
    city: str = Field(min_length=1, max_length=120)
    country_code: str = Field(default="ID", min_length=2, max_length=2)
    latitude: float = 0.0
    longitude: float = 0.0
    search_count: int = Field(default=1, ge=1)
    last_searched_by: str | None = Field(default=None, max_length=255)


@router.get("/tracked-cities")
def list_tracked_cities(db: Session = Depends(get_db)) -> list[dict]:
    rows = db.scalars(select(TrackedCity).order_by(TrackedCity.search_count.desc(), TrackedCity.id)).all()
    return [_serialize_tracked_city(r) for r in rows]


@router.post("/tracked-cities", status_code=status.HTTP_201_CREATED)
def create_tracked_city(payload: TrackedCityPayload, db: Session = Depends(get_db)) -> dict:
    city = payload.city.strip()
    if db.scalar(select(TrackedCity).where(TrackedCity.city.ilike(city))) is not None:
        raise HTTPException(status_code=409, detail="Kota terpantau sudah terdaftar")
    row = TrackedCity(
        city=city,
        country_code=payload.country_code.strip().upper(),
        latitude=payload.latitude,
        longitude=payload.longitude,
        search_count=payload.search_count,
        last_searched_by=payload.last_searched_by.strip() if payload.last_searched_by and payload.last_searched_by.strip() else "Admin",
    )
    db.add(row)
    _log_activity(db, "TRACKED_CITY_CREATED", f"Menambahkan kota terpantau {row.city}")
    db.commit()
    db.refresh(row)
    return _serialize_tracked_city(row)


@router.put("/tracked-cities/{city_id}")
def update_tracked_city(city_id: int, payload: TrackedCityPayload, db: Session = Depends(get_db)) -> dict:
    row = db.get(TrackedCity, city_id)
    if row is None:
        raise HTTPException(status_code=404, detail="Kota terpantau tidak ditemukan")
    city = payload.city.strip()
    duplicate = db.scalar(select(TrackedCity).where(TrackedCity.city.ilike(city), TrackedCity.id != city_id))
    if duplicate is not None:
        raise HTTPException(status_code=409, detail="Nama kota sudah terdaftar")
    row.city = city
    row.country_code = payload.country_code.strip().upper()
    row.latitude = payload.latitude
    row.longitude = payload.longitude
    row.search_count = payload.search_count
    if payload.last_searched_by is not None:
        row.last_searched_by = payload.last_searched_by.strip() or None
    _log_activity(db, "TRACKED_CITY_UPDATED", f"Memperbarui kota terpantau {row.city}")
    db.commit()
    db.refresh(row)
    return _serialize_tracked_city(row)


@router.delete("/tracked-cities/{city_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_tracked_city(city_id: int, db: Session = Depends(get_db)) -> Response:
    row = db.get(TrackedCity, city_id)
    if row is None:
        raise HTTPException(status_code=404, detail="Kota terpantau tidak ditemukan")
    city = row.city
    db.delete(row)
    _log_activity(db, "TRACKED_CITY_DELETED", f"Menghapus kota terpantau {city}")
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


# ---------------------------------------------------------------------------
# Cache Stats
# ---------------------------------------------------------------------------


@router.get("/cache-stats")
def cache_stats(db: Session = Depends(get_db)) -> dict:
    now = datetime.now(timezone.utc)
    rows = db.scalars(select(WeatherCache)).all()
    active = sum(
        1
        for r in rows
        if (r.expires_at if r.expires_at.tzinfo else r.expires_at.replace(tzinfo=timezone.utc)) > now
    )
    return {
        "active_entries": active,
        "total_entries": len(rows),
        "ttl_minutes": 10,
    }
