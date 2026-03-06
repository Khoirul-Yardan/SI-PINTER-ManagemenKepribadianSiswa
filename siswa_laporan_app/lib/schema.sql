-- ====================================================================
-- SCHEMA DATABASE SUPABASE - LAPORAN KEPRIBADIAN SISWA
-- ====================================================================
-- File ini berisi semua SQL queries untuk setup database di Supabase
-- Copy-paste seluruh file ke SQL Editor Supabase dan jalankan
-- ====================================================================

-- ====================================================================
-- 1. TABLE USERS (Guru & Operator)
-- ====================================================================

CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  email TEXT UNIQUE NOT NULL,
  nama TEXT NOT NULL,
  role TEXT NOT NULL DEFAULT 'guru' CHECK (role IN ('guru', 'operator')),
  tipe_guru TEXT CHECK (tipe_guru IN ('mata_pelajaran', 'ketertiban', 'bk')),
  mata_pelajaran TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes untuk performa
CREATE INDEX IF NOT EXISTS idx_users_email ON users(email);
CREATE INDEX IF NOT EXISTS idx_users_role ON users(role);

-- Enable RLS
ALTER TABLE users ENABLE ROW LEVEL SECURITY;

-- Policies
-- Note: App menggunakan custom authentication (bukan Supabase Auth)
-- RLS policy dibuat permissive karena authorization dilakukan di app layer

-- Allow everyone (app layer bertanggung jawab untuk auth check)
CREATE POLICY "Allow inserts to users table" ON users
  FOR INSERT WITH CHECK (true);

CREATE POLICY "Allow updates to users table" ON users
  FOR UPDATE USING (true);

CREATE POLICY "Allow deletes from users table" ON users
  FOR DELETE USING (true);

CREATE POLICY "Allow selects from users table" ON users
  FOR SELECT USING (true);

-- ====================================================================
-- 2. TABLE KELAS (Kelas/Ruangan)
-- ====================================================================

CREATE TABLE IF NOT EXISTS kelas (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  nama_kelas TEXT NOT NULL UNIQUE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_kelas_nama ON kelas(nama_kelas);

ALTER TABLE kelas ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow all operations on kelas" ON kelas FOR ALL USING (true);

-- ====================================================================
-- 3. TABLE KELAS_TAHUN (Kelas per Tahun Pelajaran)
-- ====================================================================

CREATE TABLE IF NOT EXISTS kelas_tahun (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  kelas_id UUID NOT NULL REFERENCES kelas(id) ON DELETE CASCADE,
  tahun_pelajaran TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(kelas_id, tahun_pelajaran)
);

CREATE INDEX IF NOT EXISTS idx_kelas_tahun_kelas ON kelas_tahun(kelas_id);
CREATE INDEX IF NOT EXISTS idx_kelas_tahun_tahun ON kelas_tahun(tahun_pelajaran);

ALTER TABLE kelas_tahun ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow all operations on kelas_tahun" ON kelas_tahun FOR ALL USING (true);

-- ====================================================================
-- 4. TABLE KELAS_WALI (Wali Kelas - Multiple per Kelas_Tahun)
-- ====================================================================

CREATE TABLE IF NOT EXISTS kelas_wali (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  kelas_tahun_id UUID NOT NULL REFERENCES kelas_tahun(id) ON DELETE CASCADE,
  guru_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  assigned_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(kelas_tahun_id, guru_id)
);

CREATE INDEX IF NOT EXISTS idx_kelas_wali_tahun ON kelas_wali(kelas_tahun_id);
CREATE INDEX IF NOT EXISTS idx_kelas_wali_guru ON kelas_wali(guru_id);

ALTER TABLE kelas_wali ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow all operations on kelas_wali" ON kelas_wali FOR ALL USING (true);

-- ====================================================================
-- 5. TABLE KELAS_BK (Guru BK - Multiple per Kelas_Tahun)
-- ====================================================================

CREATE TABLE IF NOT EXISTS kelas_bk (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  kelas_tahun_id UUID NOT NULL REFERENCES kelas_tahun(id) ON DELETE CASCADE,
  guru_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  assigned_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(kelas_tahun_id, guru_id)
);

CREATE INDEX IF NOT EXISTS idx_kelas_bk_tahun ON kelas_bk(kelas_tahun_id);
CREATE INDEX IF NOT EXISTS idx_kelas_bk_guru ON kelas_bk(guru_id);

ALTER TABLE kelas_bk ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow all operations on kelas_bk" ON kelas_bk FOR ALL USING (true);

-- ====================================================================
-- 6. TABLE STUDENTS (Siswa)
-- ====================================================================

CREATE TABLE IF NOT EXISTS students (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  nis TEXT UNIQUE NOT NULL,
  nama TEXT NOT NULL,
  kelas TEXT NOT NULL,
  kelas_tahun_id UUID REFERENCES kelas_tahun(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_students_nis ON students(nis);
CREATE INDEX IF NOT EXISTS idx_students_kelas ON students(kelas);
CREATE INDEX IF NOT EXISTS idx_students_nama ON students(nama);

-- Enable RLS
ALTER TABLE students ENABLE ROW LEVEL SECURITY;

-- Policies - Semua bisa lihat, hanya operator yang bisa ubah
CREATE POLICY "Anyone can view students" ON students
  FOR SELECT USING (TRUE);

CREATE POLICY "Operators can insert students" ON students
  FOR INSERT WITH CHECK (
    EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role = 'operator')
  );

CREATE POLICY "Operators can update students" ON students
  FOR UPDATE USING (
    EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role = 'operator')
  );

CREATE POLICY "Operators can delete students" ON students
  FOR DELETE USING (
    EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role = 'operator')
  );

-- ====================================================================
-- 3. TABLE VIOLATIONS (Pelanggaran)
-- ====================================================================

CREATE TABLE IF NOT EXISTS violations (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  nis_student TEXT NOT NULL REFERENCES students(nis) ON DELETE CASCADE,
  nama_student TEXT NOT NULL,
  kelas TEXT NOT NULL,
  tipe_perlanggaran TEXT NOT NULL,
  skor INTEGER NOT NULL CHECK (skor > 0),
  deskripsi TEXT,
  tanggal TIMESTAMPTZ NOT NULL,
  status TEXT NOT NULL DEFAULT 'aktif' CHECK (status IN ('aktif', 'ditindak')),
  input_by_teacher_id UUID NOT NULL REFERENCES users(id),
  input_by_teacher_name TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_violations_nis ON violations(nis_student);
CREATE INDEX IF NOT EXISTS idx_violations_status ON violations(status);
CREATE INDEX IF NOT EXISTS idx_violations_tanggal ON violations(tanggal DESC);
CREATE INDEX IF NOT EXISTS idx_violations_teacher ON violations(input_by_teacher_id);

-- Enable RLS
ALTER TABLE violations ENABLE ROW LEVEL SECURITY;

-- Policies
CREATE POLICY "Anyone can view violations" ON violations
  FOR SELECT USING (TRUE);

CREATE POLICY "Teachers and operators can insert violations" ON violations
  FOR INSERT WITH CHECK (
    input_by_teacher_id = auth.uid()
    OR EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role = 'operator')
  );

CREATE POLICY "Teachers and operators can update violations" ON violations
  FOR UPDATE USING (
    input_by_teacher_id = auth.uid()
    OR EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role = 'operator')
  );

CREATE POLICY "Operators can delete violations" ON violations
  FOR DELETE USING (
    EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role = 'operator')
  );

-- ====================================================================
-- 4. TABLE ACTIONS (Tindakan)
-- ====================================================================

CREATE TABLE IF NOT EXISTS actions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  nis_student TEXT NOT NULL REFERENCES students(nis) ON DELETE CASCADE,
  nama_student TEXT NOT NULL,
  violation_id UUID NOT NULL REFERENCES violations(id) ON DELETE CASCADE,
  tipe_perlanggaran TEXT NOT NULL,
  skor_perlanggaran INTEGER NOT NULL,
  tindakan TEXT NOT NULL,
  catatan TEXT,
  tanggal_tindakan TIMESTAMPTZ NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'selesai', 'dibatalkan')),
  action_by_teacher_id UUID NOT NULL REFERENCES users(id),
  action_by_teacher_name TEXT NOT NULL,
  tipe_guru_aksi TEXT NOT NULL CHECK (tipe_guru_aksi IN ('bk', 'ketertiban')),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_actions_nis ON actions(nis_student);
CREATE INDEX IF NOT EXISTS idx_actions_status ON actions(status);
CREATE INDEX IF NOT EXISTS idx_actions_violation ON actions(violation_id);
CREATE INDEX IF NOT EXISTS idx_actions_teacher ON actions(action_by_teacher_id);
CREATE INDEX IF NOT EXISTS idx_actions_tanggal ON actions(tanggal_tindakan DESC);

-- Enable RLS
ALTER TABLE actions ENABLE ROW LEVEL SECURITY;

-- Policies
CREATE POLICY "Anyone can view actions" ON actions
  FOR SELECT USING (TRUE);

CREATE POLICY "BK and Ketertiban can insert actions" ON actions
  FOR INSERT WITH CHECK (
    action_by_teacher_id = auth.uid()
    OR EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role = 'operator')
  );

CREATE POLICY "BK and Ketertiban can update actions" ON actions
  FOR UPDATE USING (
    action_by_teacher_id = auth.uid()
    OR EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role = 'operator')
  );

CREATE POLICY "Operators can delete actions" ON actions
  FOR DELETE USING (
    EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role = 'operator')
  );

-- ====================================================================
-- 5. SEED DATA (OPSIONAL - untuk testing awal)
-- ====================================================================
-- CATATAN: Anda perlu membuat auth users terlebih dahulu
-- melalui UI Supabase Authentication, baru insert ke tabel users

-- Insert Users (sesuaikan ID dengan auth user yang sudah dibuat)
-- Contoh jika ID auth user adalah: f1234567-1234-1234-1234-123456789012

-- INSERT INTO users (email, nama, role, tipe_guru, mata_pelajaran) VALUES
-- ('guru_mtk@sekolah.com', 'Ibu Siti Nurhaliza', 'guru', 'mata_pelajaran', 'Matematika'),
-- ('guru_bahasa@sekolah.com', 'Pak Budi Santoso', 'guru', 'mata_pelajaran', 'Bahasa Indonesia'),
-- ('guru_ketertiban@sekolah.com', 'Pak Ahmad Wijaya', 'guru', 'ketertiban', NULL),
-- ('guru_bk@sekolah.com', 'Ibu Dewi Lestari', 'guru', 'bk', NULL),
-- ('operator@sekolah.com', 'Operator Sekolah', 'operator', NULL, NULL);

-- Insert Students
INSERT INTO students (nis, nama, kelas) VALUES
('001', 'Ahmad Rizki', 'X-A'),
('002', 'Siti Aminah', 'X-A'),
('003', 'Budi Hermawan', 'X-B'),
('004', 'Rani Putri', 'X-B'),
('005', 'Doni Saputra', 'X-A')
ON CONFLICT DO NOTHING;

-- ====================================================================
-- 6. USEFUL QUERIES
-- ====================================================================

-- Lihat semua users
-- SELECT id, email, nama, role, tipe_guru FROM users ORDER BY nama;

-- Lihat semua siswa
-- SELECT * FROM students ORDER BY nama;

-- Lihat pelanggaran aktif dengan detail
-- SELECT v.*, s.nama as student_name
-- FROM violations v
-- LEFT JOIN students s ON v.nis_student = s.nis
-- WHERE v.status = 'aktif'
-- ORDER BY v.tanggal DESC;

-- Lihat tindakan aktif dengan detail
-- SELECT a.*, v.tipe_perlanggaran
-- FROM actions a
-- LEFT JOIN violations v ON a.violation_id = v.id
-- WHERE a.status = 'aktif'
-- ORDER BY a.tanggal_tindakan DESC;

-- Lihat laporan yang sudah ditindak
-- SELECT a.*, v.tipe_perlanggaran
-- FROM actions a
-- LEFT JOIN violations v ON a.violation_id = v.id
-- WHERE a.status = 'dilaporkan'
-- ORDER BY a.tanggal_tindakan DESC;

-- Lihat total skor pelanggaran per siswa
-- SELECT 
--   nis_student,
--   nama_student,
--   COUNT(*) as jumlah_pelanggaran,
--   SUM(skor) as total_skor,
--   MAX(tanggal) as pelanggaran_terakhir
-- FROM violations
-- GROUP BY nis_student, nama_student
-- ORDER BY total_skor DESC;

-- Lihat pelanggaran siswa tertentu (ganti '001' dengan NIS)
-- SELECT * FROM violations
-- WHERE nis_student = '001'
-- ORDER BY tanggal DESC;

-- Lihat tindakan siswa tertentu (ganti '001' dengan NIS)
-- SELECT * FROM actions
-- WHERE nis_student = '001'
-- ORDER BY tanggal_tindakan DESC;

-- ====================================================================
-- 7. MANAGEMENT QUERIES
-- ====================================================================

-- Update nama siswa
-- UPDATE students SET nama = 'Nama Baru' WHERE nis = '001';

-- Update guru (ganti tipe atau mata pelajaran)
-- UPDATE users SET tipe_guru = 'ketertiban', mata_pelajaran = NULL WHERE email = 'guru@example.com';

-- Hapus siswa (akan cascade ke violations dan actions)
-- DELETE FROM students WHERE nis = '999';

-- Batch update status pelanggaran menjadi ditindak untuk siswa tertentu
-- UPDATE violations SET status = 'ditindak' WHERE nis_student = '001' AND status = 'aktif';

-- ====================================================================
-- File selesai - Database schema siap digunakan!
-- ====================================================================
