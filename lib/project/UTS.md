# UTS Pemrograman Mobile

## WeatherInsight Mobile

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white)
![Status](https://img.shields.io/badge/Status-Prototipe-orange)

---

## Daftar Isi

1. [Identitas & Tentang Proyek](#1-identitas--tentang-proyek)
2. [Wireframe (Low-Fidelity)](#2-wireframe-low-fidelity)
3. [Mockup (High-Fidelity)](#3-mockup-high-fidelity)
4. [Panduan Menjalankan, Troubleshooting & Struktur File](#4-panduan-menjalankan-troubleshooting--struktur-file)
5. [Pengembangan Lanjutan](#5-pengembangan-lanjutan)

---

## 1. Identitas & Tentang Proyek

### Identitas Mahasiswa

| | |
|---|---|
| **Nama** | Wilson Fabian |
| **NIM** | 20240801098 |
| **Program Studi** | Teknik Informatika |
| **Fakultas** | Ilmu Komputer |
| **Mata Kuliah** | Pemrograman Mobile CR002 |
| **Tugas** | Ujian Tengah Semester |

### Tentang Proyek

**WeatherInsight Mobile** adalah prototipe aplikasi mobile informasi dan manajemen cuaca yang dibuat dengan **Flutter**. Aplikasi mengikuti desain antarmuka (wireframe dan mockup) yang sudah dirancang sebelumnya.

Aplikasi memiliki dua peran:

- **Pengguna**: melihat cuaca saat ini, prakiraan, kota favorit, peta cuaca, dan perbandingan cuaca antar kota.
- **Administrator**: memantau statistik, mengatur ambang batas risiko cuaca (*weather rules*), mengelola peran dan pengguna, serta melihat log aktivitas dan log API.

Saat ini aplikasi masih berupa **prototipe antarmuka**: tampilan dan alur navigasi sudah dapat dicoba, tetapi fitur-fiturnya belum berfungsi penuh dan masih menggunakan **data contoh (mock)**, sehingga dapat diuji tanpa server. Rencana penyempurnaan fitur dijelaskan pada bagian [Pengembangan Lanjutan](#5-pengembangan-lanjutan).

### Dokumen dan Desain

| Dokumen | Tautan |
|---|---|
| Business Requirement Document | [BRD - WeatherInsight Mobile.pdf](docs-project/BRD%20-%20WeatherInsight%20Mobile.pdf) |
| Product Requirement Document | [PRD WeatherInsight Mobile.pdf](docs-project/PRD%20WeatherInsight%20Mobile.pdf) |

---

## 2. Wireframe (Low-Fidelity)

Wireframe berada di folder [`docs-project/wireframe/`](docs-project/wireframe/).

### 2.1 Sisi Pengguna

Wireframe terbaru sisi pengguna mencakup seluruh layar serta rincian lima layar pengguna.

<table>
  <tr>
    <td align="center" valign="top" colspan="3"><img src="docs-project/wireframe/Wireframe_Semua_Layar.png" alt="Wireframe Semua Layar Pengguna" width="100%"></td>
  </tr>
  <tr>
    <td align="center" valign="top" colspan="3"><b>Semua Layar Pengguna</b></td>
  </tr>
  <tr>
    <td align="center" valign="top" width="33%"><img src="docs-project/wireframe/Wireframe_U1.png" alt="Wireframe U1" width="100%"></td>
    <td align="center" valign="top" width="33%"><img src="docs-project/wireframe/Wireframe_U2.png" alt="Wireframe U2" width="100%"></td>
    <td align="center" valign="top" width="33%"><img src="docs-project/wireframe/Wireframe_U3.png" alt="Wireframe U3" width="100%"></td>
  </tr>
  <tr>
    <td align="center" valign="top"><b>Wireframe U1</b></td>
    <td align="center" valign="top"><b>Wireframe U2</b></td>
    <td align="center" valign="top"><b>Wireframe U3</b></td>
  </tr>
  <tr>
    <td align="center" valign="top" width="33%"><img src="docs-project/wireframe/Wireframe_U4.png" alt="Wireframe U4" width="100%"></td>
    <td align="center" valign="top" width="33%"><img src="docs-project/wireframe/Wireframe_U5.png" alt="Wireframe U5" width="100%"></td>
    <td width="33%"></td>
  </tr>
  <tr>
    <td align="center" valign="top"><b>Wireframe U4</b></td>
    <td align="center" valign="top"><b>Wireframe U5</b></td>
    <td></td>
  </tr>
</table>

---

## 3. Mockup (High-Fidelity)

Mockup berada di folder [`docs-project/mockup/`](docs-project/mockup/).

### 3.1 Sisi Pengguna

<table>
  <tr>
    <td align="center" valign="top" width="33%"><img src="docs-project/mockup/login.png" alt="Mockup Login" width="100%"></td>
    <td align="center" valign="top" width="33%"><img src="docs-project/mockup/beranda.png" alt="Mockup Beranda" width="100%"></td>
    <td align="center" valign="top" width="33%"><img src="docs-project/mockup/beranda2.png" alt="Mockup Beranda 2" width="100%"></td>
  </tr>
  <tr>
    <td align="center" valign="top"><b>Login</b></td>
    <td align="center" valign="top"><b>Beranda</b></td>
    <td align="center" valign="top"><b>Beranda 2</b></td>
  </tr>
  <tr>
    <td align="center" valign="top" width="33%"><img src="docs-project/mockup/peta.png" alt="Mockup Peta Cuaca" width="100%"></td>
    <td align="center" valign="top" width="33%"><img src="docs-project/mockup/bandingkan.png" alt="Mockup Perbandingan Cuaca" width="100%"></td>
    <td width="33%"></td>
  </tr>
  <tr>
    <td align="center" valign="top"><b>Peta Cuaca</b></td>
    <td align="center" valign="top"><b>Perbandingan Cuaca</b></td>
    <td></td>
  </tr>
</table>

### 3.2 Sistem Desain

| Aspek | Penjelasan |
|---|---|
| **Palet warna** | Tampilan bersih dengan kontras tinggi; warna hijau, kuning, dan merah untuk tingkat risiko (Rendah, Sedang, Tinggi) |
| **Tipografi** | Font kustom dari `assets/fonts/` dengan hierarki judul, subjudul, dan isi yang konsisten |
| **Komponen** | Komponen yang sama dipakai di semua layar: top bar, bottom navigation, kartu statistik, chip risiko, tombol utama |

---

## 4. Panduan Menjalankan, Troubleshooting & Struktur File

### 4.1 Prasyarat

- Flutter SDK (versi `>= 3.5.3`) dan Dart SDK
- Android Studio atau VS Code dengan ekstensi Flutter & Dart
- Emulator Android, perangkat fisik (USB Debugging aktif), atau Chrome (Web)

### 4.2 Langkah Menjalankan

**1. Clone repository**

```bash
git clone https://github.com/wilson092/pemograman-mobile.git
cd pemograman-mobile
```

**2. Install dependensi**

```bash
flutter pub get
```

**3. Verifikasi lingkungan**

```bash
flutter doctor
flutter devices
```

**4. Jalankan aplikasi**

> Jalankan perintah dari root repository; entry point WeatherInsight adalah `lib/project/mobile/lib/app/main.dart`.

```bash
# Device / emulator default
flutter run -t lib/project/mobile/lib/app/main.dart

# Memilih device tertentu (contoh: emulator Android)
flutter run -t lib/project/mobile/lib/app/main.dart -d emulator-5554

# Menjalankan di Chrome (Web)
flutter run -t lib/project/mobile/lib/app/main.dart -d chrome

# Mode release
flutter run -t lib/project/mobile/lib/app/main.dart --release
```

**5. Jalankan pengujian dan analisis kode**

```bash
flutter test
flutter analyze lib/project/mobile/lib/app/ test/
```

### 4.3 Alur Mencoba Aplikasi

| Langkah | Peran | Yang dicoba |
|---|---|---|
| 1 | Pengguna | Login, lalu buka **Beranda** (cuaca saat ini, angin, kelembapan, ISPU) |
| 2 | Pengguna | Buka **Prakiraan & Favorit**, **Peta Cuaca**, dan **Perbandingan Cuaca** |
| 3 | Administrator | Login sebagai admin, lihat **Dashboard Statistik** |
| 4 | Administrator | Coba **Weather Rules**, **Manajemen Peran**, **Manajemen Pengguna**, **Log Aktivitas**, dan **Log API** |

### 4.4 Troubleshooting

| Masalah | Solusi |
|---|---|
| `flutter devices` tidak menampilkan perangkat | Jalankan emulator terlebih dahulu atau aktifkan USB Debugging |
| `adb: failed to check server version` / `Address already in use` | Matikan ADB lalu jalankan ulang: `adb kill-server && adb start-server` |
| Aplikasi yang terbuka bukan WeatherInsight | Pastikan memakai `-t lib/project/mobile/lib/app/main.dart` dari root |
| Error dependensi setelah clone | Jalankan `flutter clean` lalu `flutter pub get` |

### 4.5 Struktur File (`lib/project/mobile/lib/app/`)

```text
lib/project/mobile/lib/app/
├── main.dart
├── core/          # Tema (app_colors.dart), tipografi, dimensi, routing GoRouter
├── data/          # Model, mock repository, provider Riverpod
├── features/      # Modul per fitur
│   ├── auth/
│   ├── home/
│   ├── map/
│   ├── compare/
│   └── admin/
└── widgets/       # Komponen UI reusable
```

| Folder | Isi |
|---|---|
| `core/` | Warna (`app_colors.dart`), tipografi, dimensi, dan routing dengan **GoRouter** |
| `data/` | Model (`weather_data`, `risk_rules`, `role`, dll), mock repository (`mock_weather_repository.dart`, `mock_admin_repository.dart`), dan state provider **Riverpod** |
| `features/` | Pemisahan modular per fitur: `auth`, `home`, `map`, `compare`, `admin` |
| `widgets/` | Komponen reusable: TopBar, BottomNav, StatCard, RiskChip, PrimaryButton, dll |



## 5. Pengembangan Lanjutan

Aplikasi pada saat ini masih berstatus **prototipe**. Fokusnya adalah menyajikan antarmuka dan alur navigasi sesuai desain, sedangkan fitur-fiturnya belum berfungsi penuh. Fitur-fitur yang sudah tampil sebagai layar akan dilengkapi pada tahap pengembangan berikutnya.

### 5.1 Rencana Pengembangan Fitur

| Fitur | Kondisi Saat Ini (Prototipe) | Rencana Pengembangan |
|---|---|---|
| **Login & Peran** | Tampilan login dan pemisahan layar Pengguna / Admin | Otentikasi sungguhan dan pembatasan akses berdasarkan peran |
| **Beranda Cuaca** | Menampilkan data cuaca contoh | Data cuaca real-time sesuai lokasi pengguna |
| **Prakiraan & Favorit** | Tampilan prakiraan dan daftar kota favorit | Prakiraan dari API dan penyimpanan kota favorit per pengguna |
| **Peta Cuaca** | Tampilan peta dengan pin dan detail lokasi | Peta interaktif dengan data cuaca dan risiko tiap lokasi |
| **Perbandingan Cuaca** | Tampilan perbandingan 2 kota dengan data contoh | Pembandingan cuaca antar kota secara dinamis dengan data nyata |
| **Weather Rules (Admin)** | Tampilan ambang batas risiko | Ambang batas dapat diubah dan langsung memengaruhi analisis risiko |
| **Manajemen Peran & Pengguna** | Tampilan daftar peran dan pengguna | Tambah, ubah, dan nonaktifkan pengguna serta pengaturan peran |
| **Log Aktivitas & Log API** | Tampilan log dengan data contoh | Pencatatan aktivitas dan permintaan API yang sebenarnya |

### 5.2 Tahapan yang Direncanakan

| Tahap | Pekerjaan |
|---|---|
| 1 | Menghubungkan aplikasi ke **OpenWeather API** dengan membuat repository baru (tanpa mengubah layer UI) |
| 2 | Melengkapi fitur utama sisi Pengguna: beranda, prakiraan, favorit, peta, dan perbandingan cuaca |
| 3 | Melengkapi fitur sisi Administrator: weather rules, manajemen peran dan pengguna, serta log |
| 4 | Menambahkan otentikasi, penyimpanan data ke backend, dan pengujian menyeluruh |

Arsitektur *Repository Pattern* yang sudah dipakai pada prototipe ini membuat transisi dari data mock ke data nyata dapat dilakukan tanpa merombak tampilan.