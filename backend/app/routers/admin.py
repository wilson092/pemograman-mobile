from fastapi import APIRouter, Depends
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import ActivityLog, ApiLog, User, WeatherRule

router = APIRouter(prefix="/api/v1/admin", tags=["admin"])


@router.get("/users")
def list_users(db: Session = Depends(get_db)) -> list[dict]:
    users = db.scalars(select(User).order_by(User.id)).all()
    return [{"id": u.id, "name": u.name, "email": u.email, "role": u.role, "is_active": u.is_active} for u in users]


@router.get("/weather-rules")
def list_weather_rules(db: Session = Depends(get_db)) -> list[dict]:
    rows = db.scalars(select(WeatherRule).order_by(WeatherRule.id)).all()
    return [{"id": r.id, "name": r.name, "min_temperature": r.min_temperature,
             "max_temperature": r.max_temperature, "level": r.level} for r in rows]


@router.get("/activity-logs")
def list_activity_logs(db: Session = Depends(get_db)) -> list[dict]:
    rows = db.scalars(select(ActivityLog).order_by(ActivityLog.created_at.desc()).limit(100)).all()
    return [{"id": r.id, "action_code": r.action_code, "message": r.message,
             "actor_email": r.actor_email, "created_at": r.created_at} for r in rows]


@router.get("/api-logs")
def list_api_logs(db: Session = Depends(get_db)) -> list[dict]:
    rows = db.scalars(select(ApiLog).order_by(ApiLog.created_at.desc()).limit(100)).all()
    return [{"id": r.id, "provider": r.provider, "endpoint": r.endpoint,
             "status_code": r.status_code, "latency_ms": r.latency_ms, "created_at": r.created_at} for r in rows]
