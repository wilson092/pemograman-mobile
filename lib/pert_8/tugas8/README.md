# Tugas Pertemuan 8: TabungKu Cloud (FastAPI, MySQL, Adminer, & Flutter)

Implementasi lengkap **Bagian 7 (Tugas)** pada Modul Pertemuan 8 Pemrograman Mobile.

## Fitur yang Diimplementasikan
1. **Docker Compose (`docker-compose.yml`)**:
   - `mysql` (`mysql:8.4`) dengan healthcheck `mysqladmin ping -h 127.0.0.1` dan named volume `mysql_data`.
   - `api` (FastAPI + Uvicorn `--reload`) yang menunggu `mysql` sehat (`condition: service_healthy`).
   - `adminer` (`adminer:5`) di port `8081:8080` untuk mengelola database lewat browser (`Server: mysql`).
2. **Backend FastAPI (`backend/app/main.py`)**:
   - `GET /` — Pesan selamat datang.
   - `GET /info` — Nama aplikasi, versi, dan zona waktu server.
   - `GET /health` — Mengeksekusi `SELECT VERSION()` ke MySQL:
     - Berhasil: HTTP `200` dengan `{"status": "ok", "waktu_server", "database": "ok", "mysql_version"}`.
     - Gagal koneksi MySQL: HTTP `503` dengan `{"status": "error", "waktu_server", "database": "error", "mysql_version": null, "detail"}`.
3. **Aplikasi Flutter (`mobile/`)**:
   - Proyek mandiri (`pubspec.yaml` dengan `name: tabungku`).
   - `StatusServerPage` menampilkan status **API FastAPI** dan **Database MySQL** secara terpisah. HTTP `503` dibaca sebagai *"API hidup, database mati"*, bukan galat jaringan.
   - `PengaturanPage` + `PengaturanProvider` menyediakan dialog ubah **Alamat API Server** dengan validasi format URL (`http`/`https` + host) dan menyimpannya secara persisten di `SharedPreferences`.
   - `test/health_service_test.dart` menguji `cekServer` menggunakan `MockClient` untuk 3 kasus: HTTP `200` (sehat), HTTP `503` (database mati), dan kode lain (`500`).

## Cara Menjalankan

### 1. Menjalankan Server (Docker Compose)
```bash
cp .env.example .env
docker compose up -d --build
docker compose ps
```
Akses layanan melalui browser:
- FastAPI Health: `http://localhost:8000/health`
- Swagger UI: `http://localhost:8000/docs`
- Adminer: `http://localhost:8081`
  - **System**: `MySQL`
  - **Server**: `mysql`
  - **Username**: `tabungku` (sesuai `.env`)
  - **Password**: `rahasia_tabungku` (sesuai `.env`)
  - **Database**: `tabungku`

### 2. Menguji Skenario Database Mati (HTTP 503)
```bash
docker compose stop mysql
# Cek di browser / aplikasi Flutter -> Status API tetap hidup, Database error (503)
docker compose start mysql
```

### 3. Menjalankan Aplikasi Flutter & Unit Test
```bash
cd mobile
flutter pub get
flutter test
flutter run                                          # Emulator Android (default http://10.0.2.2:8000)
flutter run --dart-define=API_URL=http://localhost:8000   # Simulator iOS
```

> Catatan keamanan: Jangan meng-commit berkas `.env`. Berkas `.gitignore` sudah dikonfigurasi untuk mengabaikan `.env`.
