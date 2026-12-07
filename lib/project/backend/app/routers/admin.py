from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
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


class WeatherRuleUpdate(BaseModel):
    min_temperature: float
    max_temperature: float
    level: str = Field(min_length=1, max_length=20)


@router.put("/weather-rules/{rule_id}")
def update_weather_rule(rule_id: int, payload: WeatherRuleUpdate, db: Session = Depends(get_db)) -> dict:
    if payload.min_temperature >= payload.max_temperature:
        raise HTTPException(status_code=422, detail="min_temperature must be lower than max_temperature")

    rule = db.get(WeatherRule, rule_id)
    if rule is None:
        raise HTTPException(status_code=404, detail="Weather rule not found")

    rule.min_temperature = payload.min_temperature
    rule.max_temperature = payload.max_temperature
    rule.level = payload.level.strip()
    db.commit()
    db.refresh(rule)
    return {"id": rule.id, "name": rule.name, "min_temperature": rule.min_temperature,
            "max_temperature": rule.max_temperature, "level": rule.level}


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
