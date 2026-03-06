# 📖 Panduan Lengkap Penggunaan Aplikasi

## Daftar Isi
1. [Login](#login)
2. [Dashboard](#dashboard)
3. [Input Pelanggaran](#input-pelanggaran)
4. [Melihat Pelanggaran](#melihat-pelanggaran)
5. [Memberikan Tindakan](#memberikan-tindakan)
6. [Troubleshooting](#troubleshooting)

---

## 🔑 Login

### Langkah-langkah Login

1. **Buka Aplikasi** - Layar login akan tampil otomatis
2. **Masukkan Email** - Gunakan salah satu email demo yang disediakan
3. **Masukkan Password** - Ketik: `password123`
4. **Klik Tombol MASUK** - Tunggu proses loading

### Email Demo yang Tersedia

- `guru_matematik@sekolah.com` - Guru Mata Pelajaran
- `guru_bahasa@sekolah.com` - Guru Mata Pelajaran
- `guru_ketertiban@sekolah.com` - Guru Ketertiban
- `guru_bk@sekolah.com` - Guru BK

### Tips Login
- ✅ Pastikan email dan password benar
- ✅ Jika ada error, cek koneksi internet (untuk production)
- ✅ Password sudah di-hardcode untuk demo
- ℹ️ Login demo tidak menyimpan ke database, hanya di memory

---

## 📊 Dashboard

### Layar Dashboard Menampilkan

**Bagian Atas:**
- Sapaan dengan nama guru
- Tipe guru (Guru Mata Pelajaran / Ketertiban / BK)

**Bagian Tengah - Ringkasan Siswa:**
- Daftar siswa dengan pelanggaran
- Warna skor:
  - 🟢 **Hijau**: Skor < 25 (Baik)
  - 🟠 **Orange**: Skor 25-49 (Perlu Perhatian)
  - 🔴 **Merah**: Skor ≥ 50 (Kritis!)

### Fitur Dashboard

1. **Lihat Detail Siswa** - Tap kartu siswa untuk lihat detail
2. **Melihat Pelanggaran Preview** - 3 pelanggaran terakhir ditampilkan
3. **Jumlah Total Pelanggaran** - Ditampilkan per siswa

### Pop-up Warning

Jika skor siswa ≥ 50, sistem akan otomatis menampilkan pop-up warning:
- ⚠️ Muncul ketika membuka detail siswa
- 📢 Memberitahu bahwa siswa memerlukan tindakan segera
- 👤 Hanya Guru Ketertiban & BK yang bisa memberikan tindakan

---

## ✍️ Input Pelanggaran

### Siapa yang Bisa Input?
✅ **Semua guru** (Mata Pelajaran, Ketertiban, BK)

### Cara Input Pelanggaran

1. **Buka Dashboard** → Tab "Pelanggaran"
2. **Klik Tombol (+)** di bawah kanan
3. **Isi Form:**
   - **NIS Siswa**: Nomor identitas siswa
   - **Nama Siswa**: Auto-fill dari NIS (cari di data dummy)
   - **Tipe Pelanggaran**: Pilih dari dropdown
   - **Skor**: Geser slider 1-50
   - **Tanggal**: Klik untuk pilih tanggal
   - **Deskripsi**: Jelaskan detail pelanggaran

### Tipe-Tipe Pelanggaran

| No | Tipe | Deskripsi |
|----|------|-----------|
| 1 | Terlambat | Masuk kelas tidak tepat waktu |
| 2 | Tidak Mengerjakan PR | Tidak mengerjakan pekerjaan rumah |
| 3 | Menyontek | Mengerjakan soal dengan cara tidak jujur |
| 4 | Bolos Sekolah | Tidak hadir tanpa izin |
| 5 | Kurang Sopan | Berbicara tidak sopan kepada guru/teman |
| 6 | Memakai Seragam Tidak Lengkap | Tidak memakai seragam sesuai aturan |
| 7 | Berbicara Kasar | Menggunakan bahasa tidak layak |
| 8 | Berkelahi | Terlibat dalam perkelahian |
| 9 | Membawa HP ke Kelas | Membawa ponsel saat pembelajaran |
| 10 | Tidur di Kelas | Tertidur saat proses belajar |

### Sistem Penilaian Skor

- **Skor 5-10**: Ringan (Terlambat, Tidur, jadian)
- **Skor 15-20**: Sedang (Menyontek, HPdi kelas)
- **Skor 25-35**: Berat (Bolos, Berkelahi)

### Data Dummy Siswa

| NIS | Nama | Kelas |
|-----|------|-------|
| 001 | Ahmad Rizki | X-A |
| 002 | Siti Aminah | X-A |
| 003 | Budi Hermawan | X-B |
| 004 | Rani Putri | X-B |
| 005 | Doni Saputra | X-A |

### Tips Input
- ✅ Pastikan NIS sesuai dengan data siswa
- ✅ Nama akan auto-fill jika NIS valid
- ✅ Pilih skor yang sesuai dengan severity
- ✅ Deskripsi harus jelas dan detail

---

## 👀 Melihat Pelanggaran

### Tab Pelanggaran

**Menampilkan:**
- Daftar semua pelanggaran
- Urutkan: Terbaru ke tertua
- Info: NIS, Nama, Tipe, Skor, Tanggal, Guru Pembuat

### Siapa yang Bisa Lihat?
✅ **Semua guru** dapat melihat semua pelanggaran di sekolah

### Fitur di Tab Pelanggaran

1. **Scroll List** - Lihat semua pelanggaran
2. **Kartu Pelanggaran** - Klik untuk lihat detail
3. **Warna Skor** - Indikasi severity dengan warna

### Detail Pelanggaran

Klik salah satu pelanggaran untuk melihat:
- Nama dan NIS siswa
- Tipe pelanggaran
- Skor
- Deskripsi lengkap
- Tanggal dan guru pembuat

### Lihat Riwayat Siswa

1. Di Tab Pelanggaran → Lihat detail siswa
2. Atau di Dashboard → Klik kartu siswa
3. Akan muncul halaman "Detail Pelanggaran Siswa"

---

## 🎯 Memberikan Tindakan

### Siapa yang Bisa Memberi Tindakan?
- ✅ **Guru Ketertiban** - Ya
- ✅ **Guru BK** - Ya
- ❌ **Guru Mata Pelajaran** - Tidak

### Cara Memberikan Tindakan

1. **Buka Dashboard** atau **Tab Pelanggaran**
2. **Lihat Detail Siswa** - Klik nama/kartu siswa
3. **Cek Status** - Jika belum ada tindakan, akan muncul tombol "AMBIL TINDAKAN"
4. **Isi Form Tindakan:**
   - **Jenis Tindakan**: Peringatan, Hubungi Orang Tua, Skorsing, dll
   - **Hukuman/Konsekuensi**: Apa yang harus dilakukan siswa
   - **Tanggal Tindakan**: Kapan tindakan diberikan

### Contoh Tindakan

| Jenis Tindakan | Hukuman/Konsekuensi |
|---|---|
| Peringatan Lisan | - |
| Peringatan Tertulis | Membuat pernyataan |
| Hubungi Orang Tua | Koordinasi dengan wali murid |
| Tugas Tambahan | Mengerjakan soal 10 nomor |
| Piket Tambahan | Piket 3 hari |
| Skorsing | Tidak boleh sekolah 1-3 hari |

### Status Setelah Tindakan

- ✅ Setelah memberikan tindakan, siswa akan masuk di Tab **Tindakan**
- 👀 **Semua guru** bisa melihat detail tindakan yang diberikan
- 📝 Terlihat: Siapa pemberi tindakan, tanggal, jenis tindakan

---

## 📋 Tab Tindakan

### Menampilkan

- Daftar semua tindakan yang telah diberikan
- Info: Siswa, Guru pemberi tindakan, Tanggal, Jenis tindakan
- Badge: "BK" atau "Ketertiban" untuk jenis guru

### Akses

✅ **Semua guru** dapat melihat tab ini

### Fungsi

- **Monitoring** - Lihat siswa mana yang sudah ditangani
- **Tracking** - Tahu kapan dan siapa yang tindak
- **Transparansi** - Semua guru tahu progres siswa

---

## 🎨 UI & Navigasi

### Bottom Navigation Bar

3 tab utama:
1. **Dashboard** 🏠 - Ringkasan keseluruhan
2. **Pelanggaran** ⚠️ - Daftar lengkap
3. **Tindakan** 📋 - Logging tindakan

### Floating Action Button

- Muncul di Tab **Pelanggaran**
- Tombol **+** untuk input pelanggaran baru

### App Bar

- Judul aplikasi
- Menu (3 titik) untuk logout
- Nama & tipe guru

---

## ⚙️ Pengaturan & Logout

### Logout

1. **Klik Menu** (3 titik di App Bar)
2. **Pilih "Logout"**
3. **Kembali ke Login Screen**

### Ganti Akun

1. **Logout** terlebih dahulu
2. **Input email lain** untuk login sebagai guru lain

---

## 🆘 Troubleshooting

### Problem: Login Gagal
**Solusi:**
- Cek email dan password
- Password untuk semua akun: `password123`
- Email harus cocok dengan yang terdapat di list

### Problem: NIS Siswa Tidak Terbaca
**Solusi:**
- Gunakan NIS dari data dummy (001-005)
- Harap teliti saat mengetik NIS

### Problem: Tombol Tindakan Tidak Muncul
**Solusi:**
- Hanya Guru Ketertiban & BK yang bisa memberi tindakan
- Pastikan login dengan akun yang tepat

### Problem: Nama Siswa Tidak Auto-fill
**Solusi:**
- Ketik NIS dengan benar sesuai data dummy
- Tunggu beberapa detik untuk auto-fill
- Jika tidak auto-fill, ketik manual

### Problem: Data Tidak Tersimpan
**Solusi:**
- Ini adalah demo dengan data dummy
- Data hanya tersimpan dalam session
- Untuk production, integrate dengan database

### Problem: Pop-up Warning Tidak Muncul
**Solusi:**
- Pop-up hanya muncul jika skor >= 50
- Coba input pelanggaran baru dengan skor tinggi
- Detail siswa harus di-refresh untuk lihat warning

---

## 💡 Tips & Trik

### Input Cepat
1. Gunakan NIS valid agar nama auto-fill
2. Geser slider untuk skor cepat
3. Tanggal default adalah hari ini

### Monitoring Siswa
1. Di Dashboard, sortir berdasarkan warna skor
2. Siswa merah (>= 50) butuh urgent action
3 Periksa Tab Tindakan untuk lihat progress

### Percepatan Kerja
- Login dengan akun yang sesuai role
- Gunakan default date (hari ini) untuk efisiensi
- Klik kartu siswa untuk lihat detail lengkap

---

## 📞 Fitur Dukungan

Aplikasi ini masih dalam tahap demo dengan data dummy. Untuk production, dapat ditambahkan:
- Database online (Firebase/Backend)
- Sinkronisasi real-time
- Export data ke Excel/PDF
- Notifikasi ke orang tua
- Sistem nilai dan rapor terintegrasi

---

**Versi**: 1.0.0 Demo  
**Last Updated**: Februari 2026  
**Developer**: Admin Sekolah
