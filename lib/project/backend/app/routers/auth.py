from datetime import datetime, timedelta, timezone
import hashlib
import hmac
import secrets

from fastapi import APIRouter, Depends, Header, HTTPException, status
from google.auth.transport import requests as google_requests
from google.oauth2 import id_token as google_id_token
from jose import JWTError, jwt
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.config import settings
from app.database import get_db
from app.models import ActivityLog, User

router = APIRouter(prefix="/api/v1/auth", tags=["auth"])
root_auth_router = APIRouter(prefix="/auth", tags=["auth"])


def hash_password(password: str) -> str:
    salt = secrets.token_hex(16)
    digest = hashlib.pbkdf2_hmac("sha256", password.encode("utf-8"), salt.encode("utf-8"), 100_000).hex()
    return f"pbkdf2_sha256${salt}${digest}"


def verify_password(password: str, stored_hash: str) -> bool:
    if stored_hash.startswith("pbkdf2_sha256$"):
        parts = stored_hash.split("$", 2)
        if len(parts) != 3:
            return False
        _, salt, expected_digest = parts
        actual_digest = hashlib.pbkdf2_hmac("sha256", password.encode("utf-8"), salt.encode("utf-8"), 100_000).hex()
        return hmac.compare_digest(actual_digest, expected_digest)
    return hmac.compare_digest(password, stored_hash)


def _create_access_token(user: User) -> str:
    expire = datetime.now(timezone.utc) + timedelta(minutes=settings.jwt_expire_minutes)
    claims = {
        "sub": str(user.id),
        "email": user.email,
        "role": user.role,
        "exp": expire,
    }
    return jwt.encode(claims, settings.jwt_secret_key, algorithm=settings.jwt_algorithm)


def get_optional_actor(authorization: str | None = Header(default=None)) -> str:
    """Extract user email from optional Bearer JWT; fall back to 'Guest'."""
    if not authorization or not authorization.lower().startswith("bearer "):
        return "Guest"
    token = authorization[7:].strip()
    if not token:
        return "Guest"
    try:
        claims = jwt.decode(token, settings.jwt_secret_key, algorithms=[settings.jwt_algorithm])
        email = claims.get("email")
        if isinstance(email, str) and email.strip():
            return email.strip().lower()
    except JWTError:
        pass
    return "Guest"


def _serialize_auth_user(user: User) -> dict:
    return {
        "access_token": _create_access_token(user),
        "token_type": "bearer",
        "id": user.id,
        "name": user.name,
        "email": user.email,
        "role": user.role,
        "is_active": user.is_active,
    }


class RegisterPayload(BaseModel):
    name: str = Field(min_length=1, max_length=120)
    email: str = Field(min_length=3, max_length=255)
    password: str = Field(min_length=6, max_length=128)


class LoginPayload(BaseModel):
    email: str = Field(min_length=3, max_length=255)
    password: str = Field(min_length=1, max_length=128)


class GoogleLoginPayload(BaseModel):
    id_token: str = Field(min_length=10)


@router.post("/register", status_code=status.HTTP_201_CREATED)
def register(payload: RegisterPayload, db: Session = Depends(get_db)) -> dict:
    normalized_email = payload.email.strip().lower()
    if db.scalar(select(User).where(User.email == normalized_email)) is not None:
        raise HTTPException(status_code=409, detail="Email sudah terdaftar")

    user = User(
        name=payload.name.strip(),
        email=normalized_email,
        password_hash=hash_password(payload.password),
        role="user",
        is_active=True,
    )
    db.add(user)
    db.add(ActivityLog(action_code="USER_REGISTERED", message=f"Pengguna baru mendaftar: {user.email}", actor_email=user.email))
    db.commit()
    db.refresh(user)
    return _serialize_auth_user(user)


@router.post("/login")
def login(payload: LoginPayload, db: Session = Depends(get_db)) -> dict:
    normalized_email = payload.email.strip().lower()
    user = db.scalar(select(User).where(User.email == normalized_email))
    if user is None or not verify_password(payload.password, user.password_hash):
        raise HTTPException(status_code=401, detail="Email atau password tidak sesuai")
    if not user.is_active:
        raise HTTPException(status_code=403, detail="Akun Anda sedang dinonaktifkan")

    db.add(ActivityLog(action_code="USER_LOGIN", message=f"Pengguna masuk: {user.email}", actor_email=user.email))
    db.commit()
    return _serialize_auth_user(user)


def _handle_google_login(payload: GoogleLoginPayload, db: Session) -> dict:
    if not settings.google_client_id:
        raise HTTPException(status_code=503, detail="GOOGLE_CLIENT_ID belum dikonfigurasi di server")

    try:
        id_info = google_id_token.verify_oauth2_token(
            payload.id_token,
            google_requests.Request(),
            settings.google_client_id,
        )
    except ValueError as error:
        raise HTTPException(status_code=401, detail="Token Google tidak valid atau kedaluwarsa") from error

    email = str(id_info.get("email", "")).strip().lower()
    if not email or not id_info.get("email_verified", False):
        raise HTTPException(status_code=401, detail="Email Google belum terverifikasi")

    name = str(id_info.get("name") or email.split("@")[0]).strip()[:120]
    user = db.scalar(select(User).where(User.email == email))
    if user is None:
        user = User(
            name=name,
            email=email,
            password_hash=hash_password(secrets.token_urlsafe(32)),
            role="user",
            is_active=True,
        )
        db.add(user)
        db.add(ActivityLog(action_code="GOOGLE_REGISTER", message=f"Akun baru via Google Sign-In: {email}", actor_email=email))
        db.commit()
        db.refresh(user)
    else:
        if not user.is_active:
            raise HTTPException(status_code=403, detail="Akun Anda sedang dinonaktifkan")
        db.add(ActivityLog(action_code="GOOGLE_LOGIN", message=f"Masuk via Google Sign-In: {email}", actor_email=email))
        db.commit()

    return _serialize_auth_user(user)


@router.post("/google")
def login_with_google_v1(payload: GoogleLoginPayload, db: Session = Depends(get_db)) -> dict:
    return _handle_google_login(payload, db)


@root_auth_router.post("/google")
def login_with_google_root(payload: GoogleLoginPayload, db: Session = Depends(get_db)) -> dict:
    return _handle_google_login(payload, db)
