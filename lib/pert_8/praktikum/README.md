# Praktikum Pertemuan 8: TabungKu Cloud (Bagian A–F & Latihan Mandiri)

Proyek ini merupakan implementasi langkah praktikum Pertemuan 8 beserta penyelesaian **Latihan Mandiri (1–4)** pada modul.

## Struktur Folder
- `docker-compose.yml` — Orkestrasi layanan `mysql` (`mysql:8.4`) dan `api` (FastAPI).
- `.env.example` — Contoh konfigurasi kredensial database (salin ke `.env` sebelum menjalankan Docker).
- `backend/` — Layanan REST API menggunakan FastAPI + SQLAlchemy + PyMySQL.
- `mobile/` — Aplikasi Flutter TabungKu dengan pengecekan status server (`GET /health`) dan unit test `MockClient`.

## Cara Menjalankan
1. Siapkan file `.env`:
   ```bash
   cp .env.example .env
   ```
2. Jalankan layanan server dengan Docker Compose:
   ```bash
   docker compose up -d --build
   docker compose ps
   ```
3. Verifikasi endpoint di browser:
   - Beranda: `http://localhost:8000/`
   - Health check: `http://localhost:8000/health`
   - Info server (Latihan Mandiri 1): `http://localhost:8000/info`
   - Swagger UI: `http://localhost:8000/docs`
4. Jalankan aplikasi Flutter & unit test:
   ```bash
   cd mobile
   flutter pub get
   flutter test
   flutter run                                          # Emulator Android (10.0.2.2:8000)
   flutter run --dart-define=API_URL=http://localhost:8000   # Simulator iOS
   ```

---

## Ringkasan Latihan Mandiri
1. **Endpoint `GET /info`**:
   Diimplementasikan di `backend/app/main.py`, mengembalikan `nama_aplikasi`, `versi`, `zona_waktu`, dan `waktu_server`, serta terdokumentasi otomatis di `/docs`.
2. **Mengubah port API di laptop menjadi `9000` tanpa mengubah port di container**:
   - Ubah pemetaan port pada service `api` di `docker-compose.yml` dari `"8000:8000"` menjadi `"9000:8000"` (port sebelah kiri = port host/laptop, port sebelah kanan = port container Uvicorn tetap `8000`).
   - Pada Flutter, jalankan dengan parameter `--dart-define=API_URL=http://10.0.2.2:9000` (untuk emulator Android) atau `--dart-define=API_URL=http://<IP-LAPTOP>:9000` (untuk HP fisik).
3. **Persistensi Volume MySQL (`down` vs `down -v`)**:
   - Setelah membuat tabel uji melalui `docker compose exec mysql mysql -utabungku -p tabungku`, menjalankan `docker compose down` lalu `docker compose up -d` **mempertahankan tabel uji**, karena named volume `mysql_data` tidak dihapus.
   - Menjalankan `docker compose down -v` **menghapus seluruh volume** (`mysql_data`), sehingga tabel uji ikut terhapus dan database diinisialisasi ulang dari nol.
4. **Perbandingan Ukuran Image (`python:3.12-slim` vs `python:3.12`)**:
   - Image `python:3.12-slim` jauh lebih ringkas (~150–250 MB setelah dependensi terpasang) dibandingkan image `python:3.12` penuh (~1+ GB) yang menyertakan banyak kakas OS/kompilator tambahan.
   - Dapat diperiksa dengan perintah `docker images` dan `docker system df`.
