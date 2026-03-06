# Panduan Migrasi Database - Tambah Kolom tipe_guru & password_hash

## ⚠️ PENTING: Eksekusi SQL di Supabase Dashboard

Aplikasi sekarang menggunakan password hashing lokal untuk menghindari **rate limit Supabase Auth**. Kamu perlu menambahkan kolom baru di database.

## Langkah-langkah:

### 1. Buka Supabase Dashboard
- Pergi ke https://supabase.com
- Login dengan akun kamu
- Pilih project "cvekgslyryzhroygntmo"

### 2. Buka SQL Editor
- Klik sidebar → "SQL Editor"
- Klik tombol "+ New Query"

### 3. Copy & Paste SQL Berikut

```sql
-- Tambah kolom tipe_guru ke table users
ALTER TABLE users 
ADD COLUMN tipe_guru VARCHAR(50) DEFAULT 'mapel';

-- Tambah kolom wali_kelas untuk guru yang jadi wali kelas
ALTER TABLE users
ADD COLUMN wali_kelas VARCHAR(10);

-- Tambah kolom password_hash untuk login lokal
ALTER TABLE users
ADD COLUMN password_hash VARCHAR(255);

-- Tambah kolom tahun_pelajaran ke table students
ALTER TABLE students
ADD COLUMN tahun_pelajaran VARCHAR(20) DEFAULT '2024/2025';

-- Penjelasan kolom baru users:
-- tipe_guru: 'mapel', 'ketertiban', 'bk'
-- wali_kelas: kelas yang dikelola guru (contoh: '10A', '11B')
-- password_hash: SHA256 hash dari password

-- Penjelasan kolom baru students:
-- tahun_pelajaran: tahun ajaran siswa (contoh: '2024/2025')
```

### 4. Jalankan Query
- Klik tombol "Run" (atau Ctrl+Enter)
- Tunggu sampai selesai (harus ada checkmark hijau ✓)

## ✅ Keuntungan Sistem Baru:

✓ **Tidak ada Rate Limit** - Tidak perlu tergantung Supabase Auth
✓ **Setup Data Cepat** - Bisa tambah guru unlimited tanpa menunggu
✓ **Same Security** - Password di-hash dengan SHA256 sebelum disimpan
✓ **Offline Ready** - Bisa implement offline login di masa depan

## Verifikasi Kolom Baru

Untuk memastikan kolom sudah ditambah:

```sql
-- Check struktur table users
SELECT * FROM information_schema.columns 
WHERE table_name = 'users'
ORDER BY ordinal_position;
```

Harusnya ada kolom baru:
- `tipe_guru` (VARCHAR)
- `password_hash` (VARCHAR)

---

## Untuk Operator Login (Optional)

Jika ingin operator juga disimpan di database dengan password hash:

```sql
-- Insert operator hardcoded (run ini HANYA SEKALI)
INSERT INTO users (id, email, nama, role, tipe_guru, password_hash, created_at)
VALUES (
  gen_random_uuid(),
  'admin',
  'Administrator',
  'operator',
  NULL,
  '8d969eef6ecad3c29a3a873fba2f0673e3242cea2fb1d48ca189183d6e775ffa', -- hash dari 'admin123'
  NOW()
)
ON CONFLICT (email) DO NOTHING;
```

---

## Setelah Migrasi Selesai

1. Database sudah siap
2. Saat operator tambah guru:
   - Bisa pilih tipe guru (Mapel/Ketertiban/BK)
   - Password auto di-hash & disimpan
   - **TIDAK ADA RATE LIMIT**
3. Guru bisa login dengan email & password yang dibuat

🎉 Selesai!

