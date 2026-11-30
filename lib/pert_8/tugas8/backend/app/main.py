from datetime import datetime
import os
from fastapi import FastAPI
from fastapi.responses import JSONResponse
from sqlalchemy import text
from .database import engine

app = FastAPI(title="TabungKu API", version="0.1.0")


@app.get("/")
def beranda():
    return {"pesan": "Selamat datang di TabungKu API. Dokumentasi: /docs"}


@app.get("/info")
def info():
    """Mengembalikan nama aplikasi, versi, dan zona waktu server."""
    zona_waktu = os.getenv("TZ") or datetime.now().astimezone().tzname() or "UTC"
    return {
        "nama_aplikasi": app.title,
        "versi": app.version,
        "zona_waktu": zona_waktu,
        "waktu_server": datetime.now().isoformat(timespec="seconds"),
    }


@app.get("/health")
def health():
    """Memeriksa kesehatan API dan koneksi database MySQL dengan SELECT VERSION()."""
    waktu_sekarang = datetime.now().isoformat(timespec="seconds")
    try:
        with engine.connect() as conn:
            mysql_version = conn.execute(text("SELECT VERSION()")).scalar_one()
        return {
            "status": "ok",
            "waktu_server": waktu_sekarang,
            "database": "ok",
            "mysql_version": str(mysql_version),
        }
    except Exception as exc:
        return JSONResponse(
            status_code=503,
            content={
                "status": "error",
                "waktu_server": waktu_sekarang,
                "database": "error",
                "mysql_version": None,
                "detail": str(exc),
            },
        )
