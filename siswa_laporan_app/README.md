# 📱 Aplikasi Laporan Kepribadian Siswa

Aplikasi Android berbasis Flutter untuk manajemen pelanggaran dan kepribadian siswa. Sistem online yang memungkinkan guru untuk mencatat pelanggaran siswa, melihat riwayat, dan memberikan tindakan konsekuensi.1

## ✨ Fitur Utama

### 1. **Sistem Login Guru**
- Login dengan email dan password
- Tiga tipe guru: **Guru Mata Pelajaran**, **Guru Ketertiban**, **Guru BK**
- Setiap guru memiliki akses dan wewenang berbeda

### 2. **Input Pelanggaran**
- Terbuka untuk **semua guru**
- Inputkan data: NIS, Nama Siswa, Tipe Pelanggaran, Skor, Deskripsi, Tanggal
- Pilihan tipe pelanggaran yang beragam
- Skor dapat disesuaikan (1-50)

### 3. **Dashboard Terpusat**
- Ringkasan pelanggaran semua siswa
- Agregasi skor per siswa (tanpa duplikasi nama)
- Sistem warna: 🟢 Hijau (<25), 🟠 Orange (25-49), 🔴 Merah (≥50)
- Pop-up warning otomatis jika skor siswa ≥50

### 4. **Riwayat Pelanggaran**
- Urutkan berdasarkan tanggal dan guru pembuat laporan
- Lihat detail lengkap setiap pelanggaran
- Informasi: Guru pembuat laporan, tanggal, tipe pelanggaran

### 5. **Tindakan Aksi** (Hanya Guru BK & Ketertiban)
- Catat jenis tindakan/hukuman untuk siswa
- Contoh: Peringatan lisan, hubungi orang tua, skorsing, dll
- Terlihat oleh semua guru dengan nama guru dan tanggal tindakan
- Tracking untuk memastikan siswa sudah ditangani

### 6. **Tab Utama**
- **Dashboard**: Ringkasan keseluruhan
- **Pelanggaran**: Daftar lengkap semua pelanggaran
- **Tindakan**: Daftar tindakan yang telah diambil

## 👥 Tipe Guru & Wewenang

| Tipe Guru | Input Pelanggaran | Lihat Pelanggaran | Beri Tindakan |
|-----------|:-----------------:|:-----------------:|:---------:|
| Guru Mata Pelajaran | ✅ Ya | ✅ Ya | ❌ Tidak |
| Guru Ketertiban | ✅ Ya | ✅ Ya | ✅ Ya |
| Guru BK | ✅ Ya | ✅ Ya | ✅ Ya |

## 🔐 Kredensial Demo

### Guru Mata Pelajaran (Matematika)
```
Email: guru_matematik@sekolah.com
Password: password123
```

### Guru Mata Pelajaran (Bahasa Indonesia)
```
Email: guru_bahasa@sekolah.com
Password: password123
```

### Guru Ketertiban
```
Email: guru_ketertiban@sekolah.com
Password: password123
```

### Guru BK
```
Email: guru_bk@sekolah.com
Password: password123
```

## 📊 Data Dummy

Aplikasi dilengkapi dengan data dummy untuk demo:
- **5 Siswa**: Ahmad Rizki, Siti Aminah, Budi Hermawan, Rani Putri, Doni Saputra
- **4 Guru**: Sudah terdaftar sesuai tipe di atas
- **4 Pelanggaran**: Terlambat, Tidak PR, Menyontek, Bolos
- **2 Tindakan**: Sudah dicatat untuk beberapa siswa

## 🚀 Cara Menjalankan

### Requirements
- Flutter 3.10+
- Android SDK
- Device/Emulator Android

### Setup & Run

```bash
# 1. Navigate ke project directory
cd siswa_laporan_app

# 2. Download dependencies
flutter pub get

# 3. Run aplikasi
flutter run

# Untuk device spesifik
flutter run -d <device_id>
```

### Compile APK
```bash
flutter build apk --release
# APK akan tersimpan di: build/app/outputs/flutter-apk/app-release.apk
```

## 📁 Struktur Project

```
lib/
├── models/
│   ├── user_model.dart          # Model Guru
│   ├── student_model.dart       # Model Siswa
│   ├── violation_model.dart     # Model Pelanggaran
│   └── action_model.dart        # Model Tindakan
├── services/
│   └── auth_service.dart        # Logika Autentikasi (Supabase)
├── providers/
│   ├── auth_provider.dart       # State Management Auth
│   └── violation_provider.dart  # State Management Pelanggaran
├── screens/
│   ├── login_screen.dart        # Layar Login
│   ├── dashboard_screen.dart    # Layar Dashboard & Tab
│   ├── input_violation_screen.dart
│   ├── detail_violation_screen.dart
│   └── action_screen.dart
└── main.dart
```

## 🎨 Fitur UI/UX

- **Material Design 3** untuk tampilan modern
- **Responsive Design** untuk berbagai ukuran layar
- **Color Coding**: Berbeda warna untuk severity level pelanggaran
- **Smooth Navigation** antar screen
- **Pop-up Warning** untuk skor tinggi siswa

## 💾 Data Persistence

Aplikasi awalnya menggunakan **data dummy** di memory. Untuk production, data diambil dari Supabase SQL database melalui
`SupabaseService` (lihat `lib/schema.sql` untuk struktur tabel).

## 🔄 Alur Kerja

1. **Guru** login sesuai tipe
2. **Guru** view dashboard untuk melihat ringkasan
3. **Guru** dapat input pelanggaran siswa baru
4. **Semua Guru** dapat melihat riwayat pelanggaran
5. **Guru Ketertiban/BK** dapat memberikan tindakan
6. **Sistem** otomatis show warning jika skor siswa tinggi

## 📝 Tipe-Tipe Pelanggaran Tersedia

- Terlambat
- Tidak Mengerjakan PR
- Menyontek
- Bolos Sekolah
- Kurang Sopan
- Memakai Seragam Tidak Lengkap
- Berbicara Kasar
- Berkelahi
- Membawa HP ke Kelas
- Tidur di Kelas

## 🛠️ Teknologi & Dependencies

- **Flutter** 3.10+
- **Dart** 3.0+
- **Provider** v6.1+ - State Management
- **intl** v0.19+ - Localization & Formatting
- **uuid** v4.5+ - Unique ID Generation
- **Supabase** - Backend / database service

## 📄 License

Private Project

---

**Catatan**: Aplikasi ini menggunakan data dummy untuk demo. Untuk production, integrasikan dengan backend dan database yang sebenarnya.
