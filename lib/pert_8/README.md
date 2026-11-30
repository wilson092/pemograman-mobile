# Laporan Praktikum Pemrograman Mobile - Pertemuan 8
**Mata Kuliah:** Pemrograman Mobile  
**Pertemuan:** 8 (Docker Compose, MySQL, FastAPI, Adminer, dan Flutter Status Server — "TabungKu Cloud")  

---

### Identitas Mahasiswa
- **Nama:** Wilson Fabian
- **NIM:** 20240801098

---

## 1. Deskripsi Praktikum & Tugas
Pada Pertemuan 8, aplikasi **TabungKu** dari Pertemuan 7 dikembangkan menuju arsitektur **TabungKu Cloud** yang terdiri atas empat komponen utama:
1. **Database Server (`MySQL 8.4`)**: Berjalan dalam container Docker dengan penyimpanan persisten (`mysql_data` volume) dan `healthcheck`.
2. **Backend REST API (`FastAPI`)**: Berjalan di port `8000` dengan Swagger UI di `/docs`, endpoint `/info`, serta endpoint `/health` yang memeriksa konektivitas MySQL dan mengembalikan HTTP `503` saat database tidak dapat dihubungi.
3. **Database Admin (`Adminer 5`)**: Berjalan di port `8081` untuk memantau dan mengelola isi database MySQL melalui browser.
4. **Aplikasi Mobile (`Flutter`)**: Halaman **Status Server** yang membedakan HTTP `503` sebagai *"API hidup, database mati"*, dialog ubah **Alamat API** dengan validasi URL ke `SharedPreferences`, serta unit test `MockClient` untuk 3 skenario (`200`, `503`, dan kode galat lain).

---

## 2. Struktur Direktori `pert_8`
- `docs-tugas/` — Dokumentasi laporan beserta tangkapan layar di `docs-tugas/gambar/`.
- `modul/` — Modul praktikum Pertemuan 8 (`.md` & `.pdf`).
- `praktikum/` — Hasil praktikum Bagian A–F dan Latihan Mandiri 1–4.
- `tugas8/` — Implementasi lengkap Tugas Pertemuan 8 (backend, mobile, docker-compose + Adminer).

---

## 3. Dokumentasi Tampilan & Hasil Pengujian (Screenshot)

### 3.1 Status Container (`docker compose ps`)
Menunjukkan layanan `mysql` berstatus `healthy`, `api` berstatus `Up` pada port `8000`, dan `adminer` berstatus `Up` pada port `8081`.

![Docker Compose PS](docs-tugas/gambar/docker_compose_ps.png)

---

### 3.2 Dokumentasi Interaktif Swagger UI (`/docs`)
Tampilan Swagger UI pada `http://localhost:8000/docs` dengan endpoint `GET /`, `GET /health`, dan `GET /info`.

![Swagger Docs](docs-tugas/gambar/swagger_docs.png)

---

### 3.3 Adminer (`http://localhost:8081`)
Dashboard database `tabungku` setelah login dengan **Server: `mysql`**, **Username: `tabungku`**, **Database: `tabungku`**.

![Adminer](docs-tugas/gambar/adminer.png)

---

### 3.4 Pengaturan Alamat API di Flutter
Dialog pengubahan alamat API pada `PengaturanPage` dengan validasi format URL dan penyimpanan ke `SharedPreferences`.

![Pengaturan Alamat API](docs-tugas/gambar/pengaturan_api_url.png)

---

### 3.5 Status Server — Kondisi Sehat (`HTTP 200`)
`StatusServerPage` menampilkan **API FastAPI: Hidup / Terhubung (HTTP 200)** dan **Database MySQL: Terhubung (ok)** dengan versi MySQL 8.4.13, waktu server, dan latensi.

![Status Server Sehat](docs-tugas/gambar/status_server_sehat.png)

---

### 3.6 Status Server — Kondisi Database Mati (`HTTP 503`)
Setelah `docker compose stop mysql`, API merespons HTTP `503`. Flutter menampilkan **API hidup, database mati** dengan pesan galat koneksi MySQL pada kartu Database.

![Status Server 503](docs-tugas/gambar/status_server_503.png)

---

## 4. Jawaban Latihan Mandiri (Bagian 6 Modul)
1. **Endpoint `GET /info`**:  
   Ditambahkan pada `backend/app/main.py` untuk mengembalikan `nama_aplikasi`, `versi`, `zona_waktu` (`TZ` / `Asia/Jakarta`), dan `waktu_server`, serta tampil di `/docs`.
2. **Mengubah port API laptop menjadi `9000` tanpa mengubah port dalam container**:  
   Ubah pemetaan port di `docker-compose.yml` dari `"8000:8000"` menjadi `"9000:8000"`. Di Flutter, ubah alamat API menjadi `http://10.0.2.2:9000` via dialog Pengaturan.
3. **Persistensi Data MySQL (`docker compose down` vs `docker compose down -v`)**:  
   - `docker compose down` → container & network dihapus, **volume `mysql_data` tetap**, data aman.
   - `docker compose down -v` → volume `mysql_data` ikut dihapus, **seluruh data hilang permanen**.
4. **Perbandingan Ukuran Image (`python:3.12-slim` vs `python:3.12`)**:  
   `python:3.12-slim` hanya menyertakan paket minimal (~150–250 MB), jauh lebih kecil dari `python:3.12` standar (~1+ GB) yang memuat berbagai kakas pengembangan Debian.

---

## 5. Jawaban Pertanyaan Refleksi (Bagian 9 Modul)
1. **Apa yang terjadi pada data MySQL bila container dihapus?**  
   Data tetap aman karena tersimpan pada named volume `mysql_data` di luar siklus container. Data hilang hanya jika volume dihapus via `docker compose down -v` atau `docker volume rm`.
2. **Mengapa API memakai host `mysql`, sedangkan laptop memakai `localhost:3307`?**  
   Docker Compose membuat DNS internal sehingga container saling berkomunikasi via nama service (`mysql:3306`). Dari laptop, diakses lewat port yang di-publish ke host (`localhost:3307` → `"3307:3306"`).
3. **Risiko bila `depends_on` tidak memakai `condition: service_healthy`**:  
   Docker hanya menunggu container MySQL *start*, bukan siap menerima koneksi. Container `api` dapat gagal konek ke MySQL saat booting pertama karena MySQL masih inisialisasi.
4. **Mengapa emulator Android tidak bisa memakai `localhost` untuk konek ke laptop?**  
   `localhost` di emulator merujuk loopback emulator itu sendiri. Alamat khusus `10.0.2.2` adalah gateway dari emulator menuju `localhost` di mesin host.
5. **Mengapa kode status `503` lebih tepat daripada `200` saat database mati?**  
   `200 OK` berarti layanan berfungsi normal, padahal database tidak tersedia. `503 Service Unavailable` secara semantik menyatakan server merespons namun tidak dapat melayani permintaan karena gangguan dependensi.