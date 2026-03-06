# 🚀 PANDUAN INSTALASI & MENJALANKAN APLIKASI

## 📋 Daftar Isi
1. [Persyaratan Sistem](#persyaratan-sistem)
2. [Instalasi Flutter](#instalasi-flutter)
3. [Setup Proyek](#setup-proyek)
4. [Menjalankan Aplikasi](#menjalankan-aplikasi)
5. [Build APK](#build-apk)
6. [Troubleshooting](#troubleshooting)

---

## 💻 Persyaratan Sistem

### OS Windows
- **OS**: Windows 10 atau lebih baru
- **RAM**: Minimal 4GB (8GB recommended)
- **Storage**: 10GB ruang bebas
- **Git**: Sudah terinstall

### Emulator Android
- **Android Emulator** dari Android Studio
- Atau **Device fisik** dengan USB debugging enabled

---

## 📦 Instalasi Flutter

### Step 1: Download Flutter SDK

1. Buka: https://flutter.dev/docs/get-started/install/windows
2. Klik tombol **"Download"** (stable channel)
3. Extract file ke folder (misal: `C:\flutter`)

### Step 2: Update PATH

1. Buka **Environment Variables**:
   - Windows Start → "Environment Variables" → Open
   
2. Tambahkan Flutter ke PATH:
   - Klik **"New"** under User variables
   - Variable name: `PATH`
   - Variable value: `C:\flutter\bin;C:\flutter\bin\cache\dart-sdk\bin`
   - Klik **OK**

3. **Restart Command Prompt** untuk apply perubahan

### Step 3: Verify Flutter

Buka Command Prompt dan ketik:
```bash
flutter --version
flutter doctor
```

**Output yang diharapkan:**
```
✓ Flutter (Channel stable)
✓ Android toolchain
✓ Android Studio
```

---

## 📁 Setup Proyek

### Step 1: Navigate ke Project

```bash
# Buka Command Prompt/PowerShell
cd "c:\Users\yarda\OneDrive\Dokumen\FLUTTER LAPORAN KEPRIBADIAN SISWA\siswa_laporan_app"
```

### Step 2: Download Dependencies

```bash
# Download semua package yang diperlukan
flutter pub get
```

Output:
```
Running "flutter pub get" in siswa_laporan_app...
+ provider
+ intl
+ uuid
+ google_fonts
...
Got dependencies in siswa_laporan_app.
```

### Step 3: Verify Setup

```bash
# Check jika ada error
flutter analyze
```

Output:
```
No issues found! (ran in 2.0s)
```

---

## 🎮 Menjalankan Aplikasi

### Opsi 1: Menggunakan Android Emulator

#### Setup Emulator
1. Buka **Android Studio**
2. Klik **AVD Manager**
3. Klik **Create Virtual Device**
4. Pilih device (misal: Pixel 4)
5. Pilih API level (misal: Android 12)
6. Finish

#### Run di Emulator
```bash
# Start emulator
emulator -avd <nama_device>

# Dalam tab baru, run app
cd siswa_laporan_app
flutter run
```

Output:
```
Multiple devices found:
1. emulator-5554 (Pixel 4 Android 12)

Launching lib/main.dart on emulator-5554...
```

### Opsi 2: Menggunakan Device Fisik

#### Setup Device
1. Hubungkan device ke PC via USB
2. Enable **USB Debugging**:
   - Settings → About → Build number (tap 7x)
   - Developer options → USB Debugging → Enable

#### Run di Device
```bash
# Check device terdeteksi
flutter devices

# Run aplikasi
cd siswa_laporan_app
flutter run
```

### Opsi 3: Run dengan Kelompok Spesifik

```bash
# List semua device
flutter devices

# Run di device tertentu
flutter run -d emulator-5554

# Atau
flutter run -d <nama_device>
```

### Opsi 4: Run dalam Mode Debug/Release

```bash
# Debug (default, slower tapi bisa debug)
flutter run

# Release (faster, optimized)
flutter run --release

# Profile
flutter run --profile
```

---

## 📦 Build APK

### Build Debug APK
```bash
cd siswa_laporan_app
flutter build apk --debug
```

Output:
```
Building lib/main.dart for arm64...
...
✓ Built build/app/outputs/flutter-apk/app-debug.apk
```

### Build Release APK (Recommended)
```bash
cd siswa_laporan_app
flutter build apk --release
```

Output:
```
...
✓ Built build/app/outputs/flutter-apk/app-release.apk
```

### Lokasi APK
```
siswa_laporan_app\build\app\outputs\flutter-apk\
├── app-debug.apk (smaller, untuk testing)
└── app-release.apk (production, optimized)
```

### Copy APK ke Device
```bash
# Bisa transfer manual lewat File Manager
# Atau gunakan ADB:
adb install build/app/outputs/flutter-apk/app-release.apk
```

---

## 📱 Instalasi APK di Device

### Metode 1: File Manager Manual
1. Copy `app-release.apk` ke device
2. Buka File Manager di device
3. Tap APK → Install
4. Grant permissions jika ada popup

### Metode 2: ADB Command
```bash
# Pastikan device terkoneksi via USB
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

### Metode 3: Wireless (ADB over Network)
```bash
# Hubungkan device ke WiFi yang sama
# Di device: Settings → Developer options → Wireless debugging

# Di PC:
adb connect <device_ip>
adb install app-release.apk
```

---

## 🔄 Hot Reload & Hot Restart

### Saat App Sedang Running

```bash
# Hot Reload (fast, keep state)
# Tekan 'r' di terminal

# Hot Restart (slower, reset state)
# Tekan 'R' di terminal

# Quit app
# Tekan 'q' di terminal
```

---

## ⚙️ Konfigurasi Lanjutan

### Update Android SDK

```bash
# List instalasi
flutter doctor --android-licenses

# Accept licenses
flutter doctor --android-licenses
```

### Change Java Version

Jika ada conflict Gradle:
```bash
# Check current JDK
flutter config --print-all | grep java

# Set custom JDK
flutter config --jdk-dir="C:\Program Files\Java\openjdk-17"
```

### Clean Build

Jika ada issue build:
```bash
flutter clean
flutter pub get
flutter run
```

---

## 🐛 Troubleshooting

### Error: Flutter not found
**Solusi:**
```bash
# Verify PATH sudah ditambahkan
flutter --version

# Jika masih error, add manual:
set PATH=%PATH%;C:\flutter\bin
```

### Error: No devices found
**Solusi:**
```bash
# Start emulator dulu
emulator -avd <nama>

# Atau connect device USB dengan USB Debugging on
adb devices

# Then run
flutter run
```

### Error: Gradle build failed
**Solusi:**
```bash
flutter clean
flutter pub get
flutter run
```

### Error: APK not found after build
**Solusi:**
```bash
# Check lokasi output path
cd siswa_laporan_app
flutter build apk --release

# Build folder akan auto-created
# Cek: build/app/outputs/flutter-apk/
```

### Error: Port 8080 already in use
**Solusi:**
```bash
# Kill process yang pakai port
netstat -ano | findstr :8080
taskkill /PID <PID> /F

# Atau use different port
flutter run --host localhost --port 8081
```

### Device Tidak Terdeteksi USB
**Solusi:**
1. Cek USB cable (try different cable)
2. Enable USB Debugging di device
3. Terima permission di device
4. Run: `adb devices`

### App Crash Saat Buka
**Solusi:**
```bash
# Check logs
adb logcat | grep flutter

# Rebuild
flutter clean
flutter pub get
flutter run
```

---

## 📊 Monitoring & Debugging

### View Logs Real-time
```bash
# Semua logs
adb logcat

# Flutter logs only
flutter logs

# Dengan grep filter
adb logcat | grep flutter
```

### Profiling Performance
```bash
# Profile mode
flutter run --profile

# Release mode
flutter run --release
```

### DevTools (Advanced Debugging)
```bash
# Start DevTools
flutter pub global activate devtools
devtools

# Connect app
flutter run
# Akan show DevTools URL, buka di browser
```

---

## ✅ Checklist Setup

- [ ] Flutter SDK installed
- [ ] PATH updated
- [ ] `flutter doctor` shows all ✓
- [ ] Android SDK installed
- [ ] Emulator/Device ready
- [ ] Project dependencies (`flutter pub get`)
- [ ] No analyze errors (`flutter analyze`)
- [ ] App runs successfully (`flutter run`)
- [ ] Can hot reload
- [ ] APK builds successfully

---

## 🎯 Quick Reference Commands

```bash
# Navigation
cd siswa_laporan_app

# Install/Update
flutter pub get
flutter pub upgrade

# Analysis
flutter analyze
flutter doctor

# Run
flutter run
flutter run --release
flutter run -d <device_id>

# Build
flutter build apk --release
flutter build appbundle --release

# Clean
flutter clean
flutter pub get

# Logs
flutter logs
adb logcat

# Debugging
flutter run --debug
flutter run --profile

# Properties
flutter --version
flutter doctor --verbose
```

---

## 🚀 Siap Untuk Deployment?

Checklist sebelum publish:
- [ ] App berjalan smooth
- [ ] Semua fitur tested
- [ ] No console errors
- [ ] APK sign/bundle ready
- [ ] Screenshots & descriptions ready

---

## 📞 Bantuan Lebih Lanjut

### Official Resources
- Flutter Docs: https://flutter.dev/docs
- Dart Docs: https://dart.dev/guides
- StackOverflow: https://stackoverflow.com/questions/tagged/flutter

### Local Help
```bash
# Check flutter setup
flutter doctor -v

# Get help untuk command
flutter pub get --help
flutter run --help
flutter build --help
```

---

**Selamat! Aplikasi siap untuk development dan deployment.** 🎉

Untuk pertanyaan lanjutan, refer ke dokumentasi resmi atau file `PANDUAN_PENGGUNAAN.md`
