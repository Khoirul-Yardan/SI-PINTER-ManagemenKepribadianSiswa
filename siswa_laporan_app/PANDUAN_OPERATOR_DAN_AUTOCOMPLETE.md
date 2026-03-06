# Panduan Fitur Baru - Panel Operator & Autocomplete NIS

## 📋 Ringkasan Fitur Baru

Aplikasi telah diperbarui dengan 2 fitur utama:

### 1. ✅ Panel Operator untuk Management Guru & Siswa
- Panel khusus untuk akun operator (admin)
- CRUD lengkap untuk data Guru (Create, Read, Update, Delete)
- CRUD lengkap untuk data Siswa (Create, Read, Edit, Delete)
- Interface terpisah dengan tab Management Guru dan Siswa

### 2. 🔍 Autocomplete NIS dengan Debouncing
- Saat menginput NIS siswa, akan menampilkan suggestions list
- Search otomatis mencari berdasarkan NIS, Nama, atau Kelas
- Debounce 300ms untuk performa optimal (tidak membebani server)
- Nama dan Kelas otomatis terisi saat memilih siswa dari suggestion

---

## 🚀 Cara Menggunakan

### Setup Awal - Login Sebagai Operator

Operator sudah **ditentukan (hardcoded)** dengan kredensial default:

**Email:** `admin`
**Password:** `admin123`

**Langkah login:**

#### Cara 1: Gunakan Button Khusus (Mudah) ✅
1. Buka aplikasi
2. Di layar login, klik tombol **"LOGIN SEBAGAI OPERATOR"** (warna ungu)
3. ✅ Otomatis masuk ke Panel Operator

#### Cara 2: Manual Login
1. Buka aplikasi
2. Masuk dengan:
   - Email: `admin`
   - Password: `admin123`
3. Klik "MASUK"
4. ✅ Masuk ke Panel Operator

---

### Menggunakan Panel Operator

#### Tab "Guru"

**Menambah Guru Baru:**
1. Klik tombol hijau "Tambah Guru"
2. Isi form:
   - Email: email guru (primary key untuk login)
   - Nama: nama lengkap guru
   - Password: password guru (minimal 6 karakter)
   - Tipe Guru: 
     - **Guru Mata Pelajaran** - hanya bisa lapor pelanggaran
     - **Guru Ketertiban** - bisa lapor & tindak pelanggaran
     - **Guru BK** - bisa lapor & tindak pelanggaran
3. Klik "Simpan"

**Menghapus Guru:**
1. Cari guru di list
2. Klik icon trash (🗑️) merah di sebelah kanan
3. Konfirmasi hapus

**Edit Guru:**
- Saat ini fitur edit guru belum ada di UI (bisa ditambah di masa depan)
- Untuk edit, langsung modifikasi di Supabase Dashboard

#### Tab "Profil"

**Edit Informasi Operator:**
1. Klik tab "Profil" (icon ⚙️ di kanan)
2. Anda akan melihat informasi akun:
   - Email: `admin` (tidak bisa diubah)
   - Password: `admin123` (hardcoded, tidak bisa diubah)
3. Field yang bisa diubah:
   - **Nama Operator** - ganti dengan nama Anda
   - **Nomor Telepon** (opsional)
4. Klik "Simpan Perubahan"
5. ✅ Profil berhasil diperbarui!

**Catatan Penting:**
- Email dan password operator sudah ditentukan (hardcoded di code)
- Tidak bisa mengubah email/password dari aplikasi
- Jika ingin mengubah password, perlu edit di code dan build ulang aplikasi

#### Tab "Siswa"

**Menambah Siswa Baru:**
1. Klik tombol hijau "Tambah Siswa"
2. Isi form:
   - NIS: nomor identitas siswa (unik)
   - Nama: nama lengkap siswa
   - Kelas: kelas siswa (mis: "X A", "XI B")
3. Klik "Simpan"

**Mengedit Siswa:**
1. Cari siswa di list
2. Klik tombol 3-titik (⋮) di sebelah kanan baris
3. Pilih "Edit"
4. Ubah Nama dan/atau Kelas
5. Klik "Simpan"

**Menghapus Siswa:**
1. Cari siswa di list
2. Klik tombol 3-titik (⋮) di sebelah kanan baris
3. Pilih "Hapus"
4. Konfirmasi hapus

---

### Menggunakan Autocomplete NIS di Input Pelanggaran

**Flow Penggunaan:**
1. Buka "Pelanggaran" tab (atau klik FAB "+" di dashboard)
2. Di field "NIS Siswa", mulai mengetik
3. **Suggestions list akan muncul otomatis** dengan 300ms delay
4. Daftar siswa yang cocok akan ditampilkan:
   - Showing: `Nama Siswa`
   - Subtitle: `NIS • Kelas`
5. Klik salah satu siswa untuk auto-fill:
   - ✅ NIS field terisi
   - ✅ Nama field otomatis terisi (read-only)
   - ✅ Kelas field otomatis terisi
6. Lanjutkan input data pelanggaran seperti biasa

**Fitur Search:**
- Cari berdasarkan **NIS**: ketik "123456"
- Cari berdasarkan **Nama**: ketik "Budi"
- Cari berdasarkan **Kelas**: ketik "X A"
- Kombinasi pencarian juga bisa!

---

## 📁 File-File Baru yang Ditambahkan

```
lib/
├── screens/
│   └── operator_screen.dart          [NEW] - UI Panel Operator
├── utils/
│   ├── debounce.dart                 [NEW] - Utility debounce
│   └── search_helper.dart            [NEW] - Utility search siswa
└── (main.dart & input_violation_screen.dart sudah diupdate)
```

---

## 🔧 Perubahan pada File Existing

### `main.dart`
- ✅ Import `operator_screen.dart`
- ✅ Tambah route `/operator`
- ✅ Update `AuthWrapper` untuk handle role operator

### `input_violation_screen.dart`
- ✅ Tambah autocomplete suggestions
- ✅ Debounce untuk optimasi search
- ✅ Visual loading indicator saat searching
- ✅ Error handling jika siswa tidak ditemukan

### `dashboard_screen.dart`
- ✔️ Tidak perlu perubahan (compatible dengan existing)

---

## 🎯 Keamanan

### Perhatian Penting:

1. **Akun Operator Hardcoded**
   - Email: `admin` dan Password: `admin123` sudah ditentukan
   - Tidak perlu setup di Supabase Auth
   - Password hanya bisa diubah jika edit code (security reason)

2. **Role "operator" hanya bisa manage guru dan siswa**
   - Tidak bisa mengakses tab Pelanggaran/Tindakan/Laporan
   - Tidak bisa melakukan input pelanggaran

3. **Backup informasi operator:**
   - Simpan email & password di tempat aman (jika ubah password di code)
   - Jangan share dengan orang lain

4. **Database permissions:**
   - Pastikan Supabase RLS (Row Level Security) sudah dikonfigurasi
   - Operator hanya bisa modify data guru/siswa

---

## ❓ Troubleshooting

**Q: Tidak bisa login sebagai operator?**
- A:
  - Email: **`admin`** (tanpa domain)
  - Password: **`admin123`**
  - Pastikan Caps Lock OFF
  - Jika tetap gagal, cek kredensial di `AuthService.dart`

**Q: Setelah login operator, malah masuk dashboard guru?**
- A: Cek field `role` di Supabase table `users` sudah "operator" atau belum

**Q: Autocomplete NIS tidak muncul?**
- A: 
  - Pastikan data siswa sudah ada di table `students`
  - Tunggu 300ms (debounce delay) setelah mengetik
  - Check browser console untuk error message

**Q: Tidak bisa tambah guru karena error?**
- A:
  - Pastikan email belum terdaftar di Supabase Auth
  - Password minimal 6 karakter
  - Check database permissions di Supabase

**Q: Tombol edit guru tidak ada?**
- A: Fitur edit guru belum di-implement di UI (masalah known)
   - Workaround: Edit langsung di Supabase Dashboard
   - Akan ditambahkan di update mendatang

---

## 📊 Database Schema Reference

### Table: users
```
id (UUID) - Primary Key dari Supabase Auth
email (text) - Email user
nama (text) - Nama lengkap
role (text) - 'guru' atau 'operator'
tipe_guru (text) - 'mata_pelajaran', 'ketertiban', 'bk', atau null untuk operator
mata_pelajaran (text) - Nama mata pelajaran (hanya untuk guru mata_pelajaran)
created_at (timestamp)
```

### Table: students
```
id (UUID) - Primary Key
nis (text) - Nomor Identitas Siswa (unik)
nama (text) - Nama lengkap siswa
kelas (text) - Kelas siswa
created_at (timestamp)
```

---

## 💡 Tips & Trik

1. **Bulk Import Siswa:**
   - Jika data siswa banyak, lebih efisien import via Supabase CSV
   - Export template CSV dari Supabase, isi data, re-import

2. **Generate Password Aman:**
   - Gunakan online password generator untuk passcode guru
   - Bagikan via email terpisah (jangan via WhatsApp)

3. **Monitor Sistem:**
   - Cek secara berkala di Supabase untuk anomali data
   - Review logs untuk audit trail (jika Supabase logs enabled)

---

## 🐛 Known Issues

- [ ] Edit guru tidak ada di UI (hanya delete available)
  - Workaround: Edit di Supabase Dashboard
- [ ] Tidak ada validasi duplikasi NIS saat tambah siswa
  - Workaround: Cek manual sebelum tambah

---

## 🔄 Update Log

**v1.1.0 - February 28, 2026**
- ✨ Added Operator Panel dengan CRUD guru & siswa
- ✨ Added Autocomplete NIS dengan debounce
- 🐛 Fixed search performance issues
- 📚 Added comprehensive documentation

---

## 📞 Support

Jika ada pertanyaan atau bug:
1. Check troubleshooting section di atas
2. Review Supabase logs untuk error details
3. Check Flutter console output untuk stack traces

**Good luck! 🎉**
