from datetime import datetime
import os
from fastapi import FastAPI

app = FastAPI(title="TabungKu API", version="0.1.0")


@app.get("/")
def beranda():
    return {"pesan": "Selamat datang di TabungKu API. Dokumentasi: /docs"}


@app.get("/health")
def health():
    """Dipakai aplikasi Flutter untuk memastikan server dapat dihubungi."""
    return {
        "status": "ok",
        "waktu_server": datetime.now().isoformat(timespec="seconds"),
    }


@app.get("/info")
def info():
    """Latihan Mandiri 1: Informasi aplikasi, versi, dan zona waktu server."""
    zona_waktu = os.getenv("TZ") or datetime.now().astimezone().tzname() or "UTC"
    return {
        "nama_aplikasi": app.title,
        "versi": app.version,
        "zona_waktu": zona_waktu,
        "waktu_server": datetime.now().isoformat(timespec="seconds"),
    }

