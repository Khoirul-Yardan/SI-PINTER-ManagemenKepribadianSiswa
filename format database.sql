-- WARNING: This schema is for context only and is not meant to be run.
-- Table order and constraints may not be valid for execution.

CREATE TABLE public.actions (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  violation_id uuid NOT NULL,
  jenis_tindakan character varying NOT NULL,
  deskripsi text,
  tanggal_tindakan date NOT NULL,
  guru_bk_id uuid NOT NULL,
  status character varying DEFAULT 'pending'::character varying CHECK (status::text = ANY (ARRAY['pending'::character varying, 'approved'::character varying, 'rejected'::character varying]::text[])),
  tahun_pelajaran character varying DEFAULT '2024/2025'::character varying,
  created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
  updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT actions_pkey PRIMARY KEY (id),
  CONSTRAINT actions_violation_id_fkey FOREIGN KEY (violation_id) REFERENCES public.violations(id),
  CONSTRAINT actions_guru_bk_id_fkey FOREIGN KEY (guru_bk_id) REFERENCES public.users(id)
);
CREATE TABLE public.audit_log (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  action character varying NOT NULL,
  table_name character varying,
  record_id uuid,
  old_values jsonb,
  new_values jsonb,
  tahun_pelajaran character varying,
  created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
  ip_address character varying,
  CONSTRAINT audit_log_pkey PRIMARY KEY (id),
  CONSTRAINT audit_log_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id)
);
CREATE TABLE public.guru_roles (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  guru_id uuid NOT NULL,
  tahun_pelajaran character varying NOT NULL,
  role character varying NOT NULL CHECK (role::text = ANY (ARRAY['bk'::character varying, 'mapel'::character varying, 'ketertiban'::character varying, 'wali_kelas'::character varying]::text[])),
  kelas_assigned character varying,
  created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
  updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT guru_roles_pkey PRIMARY KEY (id),
  CONSTRAINT guru_roles_guru_id_fkey FOREIGN KEY (guru_id) REFERENCES public.users(id)
);
CREATE TABLE public.guru_roles_history (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  guru_id uuid NOT NULL,
  tahun_pelajaran character varying NOT NULL,
  role character varying NOT NULL,
  kelas_old character varying,
  kelas_new character varying,
  action character varying NOT NULL CHECK (action::text = ANY (ARRAY['assign'::character varying, 'update'::character varying, 'remove'::character varying]::text[])),
  changed_by uuid,
  changed_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
  reason text,
  CONSTRAINT guru_roles_history_pkey PRIMARY KEY (id),
  CONSTRAINT guru_roles_history_guru_id_fkey FOREIGN KEY (guru_id) REFERENCES public.users(id),
  CONSTRAINT guru_roles_history_changed_by_fkey FOREIGN KEY (changed_by) REFERENCES public.users(id)
);
CREATE TABLE public.kelas (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  nama_kelas character varying NOT NULL UNIQUE,
  created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
  updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT kelas_pkey PRIMARY KEY (id)
);
CREATE TABLE public.kelas_bk (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  kelas_tahun_id uuid NOT NULL,
  guru_id uuid NOT NULL,
  assigned_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT kelas_bk_pkey PRIMARY KEY (id),
  CONSTRAINT kelas_bk_kelas_tahun_id_fkey FOREIGN KEY (kelas_tahun_id) REFERENCES public.kelas_tahun(id),
  CONSTRAINT kelas_bk_guru_id_fkey FOREIGN KEY (guru_id) REFERENCES public.users(id)
);
CREATE TABLE public.kelas_tahun (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  kelas_id uuid NOT NULL,
  tahun_pelajaran character varying NOT NULL,
  created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
  updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT kelas_tahun_pkey PRIMARY KEY (id),
  CONSTRAINT kelas_tahun_kelas_id_fkey FOREIGN KEY (kelas_id) REFERENCES public.kelas(id)
);
CREATE TABLE public.kelas_wali (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  kelas_tahun_id uuid NOT NULL,
  guru_id uuid NOT NULL,
  assigned_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT kelas_wali_pkey PRIMARY KEY (id),
  CONSTRAINT kelas_wali_kelas_tahun_id_fkey FOREIGN KEY (kelas_tahun_id) REFERENCES public.kelas_tahun(id),
  CONSTRAINT kelas_wali_guru_id_fkey FOREIGN KEY (guru_id) REFERENCES public.users(id)
);
CREATE TABLE public.login_sessions (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  guru_id uuid NOT NULL,
  tahun_pelajaran character varying NOT NULL,
  login_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
  logout_at timestamp without time zone,
  session_token character varying,
  ip_address character varying,
  device_info text,
  CONSTRAINT login_sessions_pkey PRIMARY KEY (id),
  CONSTRAINT login_sessions_guru_id_fkey FOREIGN KEY (guru_id) REFERENCES public.users(id)
);
CREATE TABLE public.orangtua (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  nama character varying NOT NULL,
  email character varying NOT NULL UNIQUE,
  phone character varying,
  address text,
  pekerjaan character varying,
  hubungan_dengan_siswa character varying DEFAULT 'Orang Tua'::character varying CHECK (hubungan_dengan_siswa::text = ANY (ARRAY['Ayah'::character varying::text, 'Ibu'::character varying::text, 'Wali'::character varying::text, 'Orang Tua'::character varying::text])),
  created_by uuid,
  created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
  updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT orangtua_pkey PRIMARY KEY (id),
  CONSTRAINT orangtua_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id)
);
CREATE TABLE public.orangtua_siswa (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  orangtua_id uuid NOT NULL,
  siswa_id uuid NOT NULL,
  created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT orangtua_siswa_pkey PRIMARY KEY (id),
  CONSTRAINT orangtua_siswa_orangtua_id_fkey FOREIGN KEY (orangtua_id) REFERENCES public.orangtua(id),
  CONSTRAINT orangtua_siswa_siswa_id_fkey FOREIGN KEY (siswa_id) REFERENCES public.students(id)
);
CREATE TABLE public.prestasi (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  siswa_id uuid NOT NULL,
  guru_id uuid NOT NULL,
  nama_prestasi character varying NOT NULL,
  deskripsi text,
  tanggal_prestasi character varying NOT NULL,
  tingkat_prestasi character varying NOT NULL,
  hasil_prestasi character varying,
  tahun_pelajaran character varying NOT NULL,
  created_at character varying,
  updated_at character varying,
  created_by_nama character varying,
  CONSTRAINT prestasi_pkey PRIMARY KEY (id),
  CONSTRAINT prestasi_siswa_id_fkey FOREIGN KEY (siswa_id) REFERENCES public.students(id),
  CONSTRAINT prestasi_guru_id_fkey FOREIGN KEY (guru_id) REFERENCES public.users(id)
);
CREATE TABLE public.students (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  nisn character varying NOT NULL UNIQUE,
  nama_lengkap character varying NOT NULL,
  jenis_kelamin character varying,
  kelas character varying NOT NULL,
  nomor_absen integer,
  tanggal_lahir date,
  alamat text,
  nama_wali character varying,
  no_telepon_wali character varying,
  kelas_tahun_id uuid,
  tahun_pelajaran character varying DEFAULT '2024/2025'::character varying,
  created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
  updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT students_pkey PRIMARY KEY (id),
  CONSTRAINT students_kelas_tahun_id_fkey FOREIGN KEY (kelas_tahun_id) REFERENCES public.kelas_tahun(id)
);
CREATE TABLE public.tahun_ajaran (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  tahun character varying NOT NULL UNIQUE,
  created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
  updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT tahun_ajaran_pkey PRIMARY KEY (id)
);
CREATE TABLE public.users (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  email character varying NOT NULL UNIQUE,
  nama character varying NOT NULL,
  role character varying NOT NULL DEFAULT 'guru'::character varying CHECK (role::text = ANY (ARRAY['guru'::character varying, 'operator'::character varying, 'admin'::character varying]::text[])),
  phone character varying,
  password_hash character varying,
  current_tahun_ajar character varying DEFAULT '2024/2025'::character varying,
  created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
  updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT users_pkey PRIMARY KEY (id)
);
CREATE TABLE public.violations (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  student_id uuid NOT NULL,
  jenis_pelanggaran character varying NOT NULL,
  deskripsi text,
  tingkat_berat character varying CHECK (tingkat_berat::text = ANY (ARRAY['ringan'::character varying, 'sedang'::character varying, 'berat'::character varying]::text[])),
  skor_pelanggaran integer NOT NULL DEFAULT 0,
  tanggal_pelanggaran date NOT NULL,
  tempat_kejadian character varying,
  guru_input_id uuid NOT NULL,
  tahun_pelajaran character varying DEFAULT '2024/2025'::character varying,
  created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
  updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT violations_pkey PRIMARY KEY (id),
  CONSTRAINT violations_student_id_fkey FOREIGN KEY (student_id) REFERENCES public.students(id),
  CONSTRAINT violations_guru_input_id_fkey FOREIGN KEY (guru_input_id) REFERENCES public.users(id)
);