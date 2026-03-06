// Konfigurasi Supabase
const SUPABASE_URL = 'https://cvekgslyryzhroygntmo.supabase.co';
const SUPABASE_ANON_KEY = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImN2ZWtnc2x5cnl6aHJveWdudG1vIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzIyNDY5ODQsImV4cCI6MjA4NzgyMjk4NH0.yyQZ2ZglAgRxdTcnsi25LVZhGTpqQl40LgWd7sUrexg';

let supabase = null;
let siswaCache = [];
let currentAdminEmail = '';

window.addEventListener('DOMContentLoaded', async () => {
  supabase = window.supabase.createClient(SUPABASE_URL, SUPABASE_ANON_KEY);
  renderLogin();
});

// Shortcut Ctrl+Shift+A untuk login admin lokal
window.addEventListener('keydown', function(e) {
  const appDiv = document.getElementById('app');
  if (!appDiv || !appDiv.innerHTML.includes('Login')) return;
  if (e.ctrlKey && e.shiftKey && (e.key === 'A' || e.key === 'a')) {
    e.preventDefault();
    showAdminPasswordPrompt();
  }
});

function showAdminPasswordPrompt() {
  const password = prompt('Masukkan password admin:');
  if (!password) return;
  const ADMIN_HASH = 'e10adc3949ba59abbe56e057f20f883e'; // md5('123456')
  if (typeof md5 !== 'function') {
    Swal.fire('Error', 'MD5 library belum dimuat!', 'error');
    return;
  }
  const inputHash = md5(password);
  if (inputHash === ADMIN_HASH) {
    renderAdminPanel({ email: 'admin@local' });
  } else {
    Swal.fire('Gagal', 'Password admin salah!', 'error');
  }
}

// ==================== LOGIN ====================
function renderLogin() {
  const app = document.getElementById('app');
  app.classList.remove('admin-panel', 'orangtua-panel');
  app.innerHTML = `
    <h2><i class="fas fa-graduation-cap"></i> EduTrack</h2>
    <div class="input-group">
      <i class="fas fa-envelope"></i>
      <input id="email" type="email" placeholder="Email" autocomplete="off">
    </div>
    <div class="input-group" id="password-group" style="display: none;">
      <i class="fas fa-lock"></i>
      <input id="password" type="password" placeholder="Password (untuk admin)">
      <i class="fas fa-eye toggle-password" id="togglePassword"></i>
    </div>
    <button onclick="login()" id="loginBtn"><i class="fas fa-sign-in-alt"></i> Login</button>
    <div id="login-error" class="error" style="display:none;"></div>
    <div style="text-align: center; margin-top: 20px; color: #718096;">
      <small>Orangtua: masukkan email saja.<br>Admin: masukkan email dan password.</small>
    </div>
  `;

  // Toggle password visibility
  document.getElementById('togglePassword')?.addEventListener('click', function() {
    const pwd = document.getElementById('password');
    const type = pwd.getAttribute('type') === 'password' ? 'text' : 'password';
    pwd.setAttribute('type', type);
    this.classList.toggle('fa-eye');
    this.classList.toggle('fa-eye-slash');
  });

  // Deteksi admin untuk menampilkan field password
  document.getElementById('email').addEventListener('input', async (e) => {
    const email = e.target.value.trim();
    const pwdGroup = document.getElementById('password-group');
    if (!email) {
      pwdGroup.style.display = 'none';
      return;
    }
    const { data } = await supabase
      .from('users')
      .select('role')
      .eq('email', email)
      .maybeSingle();
    pwdGroup.style.display = (data && data.role === 'admin') ? 'block' : 'none';
  });
}

async function login() {
  const email = document.getElementById('email').value.trim();
  const password = document.getElementById('password').value;
  const btn = document.getElementById('loginBtn');
  btn.disabled = true;
  btn.innerHTML = '<i class="fas fa-spinner fa-pulse"></i> Memproses...';

  if (!email) {
    await Swal.fire('Error', 'Email wajib diisi.', 'error');
    btn.disabled = false;
    btn.innerHTML = '<i class="fas fa-sign-in-alt"></i> Login';
    return;
  }

  try {
    // Cek admin
    const { data: userData } = await supabase
      .from('users')
      .select('role, password_hash')
      .eq('email', email)
      .maybeSingle();

    if (userData && userData.role === 'admin') {
      if (!password) {
        await Swal.fire('Error', 'Password wajib diisi untuk admin.', 'error');
        btn.disabled = false;
        btn.innerHTML = '<i class="fas fa-sign-in-alt"></i> Login';
        return;
      }
      if (typeof md5 !== 'function') {
        await Swal.fire('Error', 'MD5 library belum dimuat!', 'error');
        btn.disabled = false;
        btn.innerHTML = '<i class="fas fa-sign-in-alt"></i> Login';
        return;
      }
      const inputHash = md5(password);
      if (inputHash !== userData.password_hash) {
        await Swal.fire('Gagal', 'Password salah.', 'error');
        btn.disabled = false;
        btn.innerHTML = '<i class="fas fa-sign-in-alt"></i> Login';
        return;
      }
      currentAdminEmail = email;
      renderAdminPanel({ email });
      return;
    }

    // Cek orangtua
    const { data: ortuData } = await supabase
      .from('orangtua')
      .select('id')
      .eq('email', email)
      .maybeSingle();

    if (ortuData) {
      renderOrangtuaPanel({ email });
      return;
    }

    await Swal.fire('Gagal', 'Email tidak terdaftar sebagai admin atau orangtua.', 'error');
  } catch (err) {
    console.error(err);
    await Swal.fire('Error', err.message, 'error');
  } finally {
    btn.disabled = false;
    btn.innerHTML = '<i class="fas fa-sign-in-alt"></i> Login';
  }
}

// ==================== PANEL ADMIN ====================
function renderAdminPanel(user) {
  currentAdminEmail = user.email;
  const app = document.getElementById('app');
  app.classList.add('admin-panel');
  app.classList.remove('orangtua-panel');
  app.innerHTML = `
    <h2><i class="fas fa-user-shield"></i> Panel Admin</h2>
    <p style="margin-bottom: 15px;">Selamat datang, <strong>${user.email}</strong>! 
      <button class="btn-logout" onclick="logout()" style="width: auto; padding: 8px 20px; margin-left: 20px;">
        <i class="fas fa-sign-out-alt"></i> Logout
      </button>
    </p>
    <div class="admin-container">
      <div class="admin-sidebar">
        <div class="menu-item active" data-page="dashboard"><i class="fas fa-tachometer-alt"></i> Dashboard</div>
        <div class="menu-item" data-page="siswa"><i class="fas fa-users"></i> Manajemen Siswa</div>
        <div class="menu-item" data-page="orangtua"><i class="fas fa-user-tie"></i> Manajemen Orangtua</div>
        <div class="menu-item" data-page="profil"><i class="fas fa-user-cog"></i> Profil Admin</div>
      </div>
      <div class="admin-content" id="admin-content">
        <!-- konten akan diisi oleh fungsi renderAdminPage -->
      </div>
    </div>
  `;

  // Event listener menu
  document.querySelectorAll('.menu-item').forEach(item => {
    item.addEventListener('click', () => {
      document.querySelectorAll('.menu-item').forEach(m => m.classList.remove('active'));
      item.classList.add('active');
      renderAdminPage(item.dataset.page);
    });
  });

  // Muat cache siswa
  loadSiswaCache().then(() => {
    renderAdminPage('dashboard');
  });
}

async function loadSiswaCache() {
  const { data } = await supabase.from('students').select('id, nisn, nama_lengkap, kelas');
  if (data) siswaCache = data;
}

function renderAdminPage(page) {
  const content = document.getElementById('admin-content');
  if (page === 'dashboard') renderDashboard(content);
  else if (page === 'siswa') renderSiswaPage(content);
  else if (page === 'orangtua') renderOrangtuaPage(content);
  else if (page === 'profil') renderProfilPage(content);
}

// Dashboard
function renderDashboard(content) {
  content.innerHTML = `
    <h3><i class="fas fa-tachometer-alt"></i> Dashboard</h3>
    <div style="display: flex; gap: 20px; flex-wrap: wrap;">
      <div style="flex:1; min-width:200px; background: linear-gradient(135deg, #1e3c72, #2a5298); color:white; padding:25px; border-radius:30px;">
        <i class="fas fa-users" style="font-size:2rem; opacity:0.8;"></i>
        <h4 style="margin:15px 0 5px; font-size:2rem;">${siswaCache.length}</h4>
        <p>Total Siswa</p>
      </div>
      <div style="flex:1; min-width:200px; background: linear-gradient(135deg, #2a5298, #1e3c72); color:white; padding:25px; border-radius:30px;">
        <i class="fas fa-user-tie" style="font-size:2rem; opacity:0.8;"></i>
        <h4 style="margin:15px 0 5px; font-size:2rem;" id="total-ortu">0</h4>
        <p>Total Orangtua</p>
      </div>
    </div>
  `;
  supabase.from('orangtua').select('*', { count: 'exact', head: true }).then(({ count }) => {
    document.getElementById('total-ortu').innerText = count || 0;
  });
}

// Manajemen Siswa
function renderSiswaPage(content) {
  content.innerHTML = `
    <h3><i class="fas fa-users"></i> Manajemen Siswa</h3>
    <div class="search-box">
      <input type="text" id="search-siswa" placeholder="Cari NISN / Nama...">
      <i class="fas fa-search"></i>
    </div>
    <div class="table-responsive">
      <table>
        <thead><tr><th>NISN</th><th>Nama Lengkap</th><th>Kelas</th></tr></thead>
        <tbody id="siswa-table-body"></tbody>
      </table>
    </div>
  `;
  renderSiswaTable(siswaCache);
  document.getElementById('search-siswa').addEventListener('input', (e) => {
    const keyword = e.target.value.toLowerCase();
    const filtered = siswaCache.filter(s => 
      (s.nisn && s.nisn.toLowerCase().includes(keyword)) ||
      s.nama_lengkap.toLowerCase().includes(keyword)
    );
    renderSiswaTable(filtered);
  });
}

function renderSiswaTable(data) {
  const tbody = document.getElementById('siswa-table-body');
  if (!tbody) return;
  if (data.length === 0) {
    tbody.innerHTML = '<tr><td colspan="3" style="text-align:center;">Tidak ada data</td></tr>';
    return;
  }
  tbody.innerHTML = data.map(s => `
    <tr>
      <td><span class="badge">${s.nisn || '-'}</span></td>
      <td>${s.nama_lengkap}</td>
      <td>${s.kelas}</td>
    </tr>
  `).join('');
}

// Manajemen Orangtua
function renderOrangtuaPage(content) {
  content.innerHTML = `
    <h3><i class="fas fa-user-tie"></i> Manajemen Orangtua</h3>
    <button class="btn-add" id="btnTambahOrtu"><i class="fas fa-plus"></i> Tambah Orangtua</button>
    <div class="search-box">
      <input type="text" id="search-ortu" placeholder="Cari orangtua / siswa...">
      <i class="fas fa-search"></i>
    </div>
    <div class="table-responsive">
      <table>
        <thead>
          <tr>
            <th>Nama Orangtua</th>
            <th>Email</th>
            <th>Anak (Nama - Kelas)</th>
            <th>Aksi</th>
          </tr>
        </thead>
        <tbody id="ortu-table-body"></tbody>
      </table>
    </div>
  `;

  document.getElementById('btnTambahOrtu').addEventListener('click', () => showOrtuModal());

  loadOrtuData().then(data => {
    window.ortuData = data;
    renderOrtuTable(data);
    document.getElementById('search-ortu').addEventListener('input', (e) => {
      const keyword = e.target.value.toLowerCase();
      const filtered = window.ortuData.filter(item => 
        item.ortu_nama.toLowerCase().includes(keyword) ||
        item.ortu_email.toLowerCase().includes(keyword) ||
        item.siswa_list.some(s => s.nama.toLowerCase().includes(keyword) || (s.nisn && s.nisn.includes(keyword)))
      );
      renderOrtuTable(filtered);
    });
  });
}

async function loadOrtuData() {
  const { data: ortu } = await supabase.from('orangtua').select('*');
  if (!ortu) return [];

  const result = [];
  for (let o of ortu) {
    const { data: relasi } = await supabase
      .from('orangtua_siswa')
      .select('siswa_id')
      .eq('orangtua_id', o.id);
    const siswaIds = relasi?.map(r => r.siswa_id) || [];
    const siswaList = siswaCache.filter(s => siswaIds.includes(s.id)).map(s => ({
      nama: s.nama_lengkap,
      kelas: s.kelas,
      nisn: s.nisn
    }));
    result.push({
      id: o.id,
      ortu_nama: o.nama,
      ortu_email: o.email,
      siswa_list: siswaList
    });
  }
  return result;
}

function renderOrtuTable(data) {
  const tbody = document.getElementById('ortu-table-body');
  if (!tbody) return;
  if (data.length === 0) {
    tbody.innerHTML = '<tr><td colspan="4" style="text-align:center;">Tidak ada data</td></tr>';
    return;
  }
  tbody.innerHTML = data.map(item => {
    const anakText = item.siswa_list.map(s => `${s.nama} (${s.kelas})`).join(', ') || '-';
    return `
      <tr>
        <td>${item.ortu_nama}</td>
        <td>${item.ortu_email}</td>
        <td>${anakText}</td>
        <td>
          <div class="action-buttons">
            <button class="btn-icon" onclick="editOrtu('${item.id}')"><i class="fas fa-edit"></i></button>
            <button class="btn-icon delete" onclick="deleteOrtu('${item.id}')"><i class="fas fa-trash"></i></button>
          </div>
        </td>
      </tr>
    `;
  }).join('');
}

// Fungsi global untuk tombol edit/hapus
window.editOrtu = function(id) {
  const item = window.ortuData.find(o => o.id === id);
  if (item) showOrtuModal(item);
};

window.deleteOrtu = async function(id) {
  const result = await Swal.fire({
    title: 'Hapus Orangtua?',
    text: 'Data yang dihapus tidak dapat dikembalikan.',
    icon: 'warning',
    showCancelButton: true,
    confirmButtonColor: '#e74c3c',
    cancelButtonColor: '#3085d6',
    confirmButtonText: 'Ya, hapus!',
    cancelButtonText: 'Batal'
  });

  if (!result.isConfirmed) return;

  try {
    // Hapus relasi dulu
    await supabase.from('orangtua_siswa').delete().eq('orangtua_id', id);
    // Hapus orangtua
    const { error } = await supabase.from('orangtua').delete().eq('id', id);
    if (error) throw error;

    await Swal.fire('Berhasil!', 'Orangtua berhasil dihapus.', 'success');
    renderAdminPage('orangtua'); // refresh halaman
  } catch (err) {
    Swal.fire('Gagal', err.message, 'error');
  }
};

// Modal untuk tambah/edit orangtua
function showOrtuModal(existing = null) {
  const overlay = document.createElement('div');
  overlay.className = 'modal-overlay active';
  overlay.id = 'ortuModal';
  overlay.innerHTML = `
    <div class="modal">
      <div class="modal-header">
        <h3>${existing ? 'Edit Orangtua' : 'Tambah Orangtua'}</h3>
        <button class="modal-close"><i class="fas fa-times"></i></button>
      </div>
      <div class="modal-body">
        <div class="input-group">
          <i class="fas fa-user"></i>
          <input type="text" id="modal-ortu-nama" placeholder="Nama Orangtua" value="${existing ? existing.ortu_nama : ''}">
        </div>
        <div class="input-group">
          <i class="fas fa-envelope"></i>
          <input type="email" id="modal-ortu-email" placeholder="Email" value="${existing ? existing.ortu_email : ''}">
        </div>
        <div class="siswa-search-container">
          <label>Cari & pilih siswa (bisa lebih dari satu):</label>
          <input type="text" id="search-siswa-modal" class="siswa-search-input" placeholder="Ketik NISN / Nama...">
          <div id="siswa-search-results" class="siswa-search-results"></div>
        </div>
        <div style="margin-top:20px; display:flex; gap:10px; justify-content:flex-end;">
          <button onclick="saveOrtu('${existing ? existing.id : ''}')" id="saveOrtuBtn">Simpan</button>
          <button class="btn-logout" onclick="closeModal()" style="width:auto; padding:12px 25px;">Batal</button>
        </div>
      </div>
    </div>
  `;
  document.body.appendChild(overlay);

  // Tutup modal
  overlay.querySelector('.modal-close').addEventListener('click', closeModal);
  overlay.addEventListener('click', (e) => { if (e.target === overlay) closeModal(); });

  // Inisialisasi pencarian siswa
  const searchInput = document.getElementById('search-siswa-modal');
  const resultsDiv = document.getElementById('siswa-search-results');

  // Jika edit, pre-check siswa yang sudah dipilih
  const selectedIds = existing ? existing.siswa_list.map(s => {
    const found = siswaCache.find(c => c.nama_lengkap === s.nama && c.kelas === s.kelas);
    return found ? found.id : null;
  }).filter(id => id) : [];

  function renderSiswaSearch(keyword = '') {
    const filtered = siswaCache.filter(s => 
      (s.nisn && s.nisn.toLowerCase().includes(keyword)) ||
      s.nama_lengkap.toLowerCase().includes(keyword)
    ).slice(0, 20);
    resultsDiv.innerHTML = filtered.map(s => {
      const checked = selectedIds.includes(s.id) ? 'checked' : '';
      return `
        <div class="siswa-search-item">
          <input type="checkbox" value="${s.id}" id="siswa-${s.id}" ${checked}>
          <label for="siswa-${s.id}">
            <span>${s.nama_lengkap} (${s.kelas})</span>
            <span class="siswa-info">NISN: ${s.nisn || '-'}</span>
          </label>
        </div>
      `;
    }).join('');
    if (filtered.length === 0) resultsDiv.innerHTML = '<div style="padding:10px; color:#999;">Tidak ditemukan</div>';
  }

  searchInput.addEventListener('input', (e) => renderSiswaSearch(e.target.value.toLowerCase()));
  renderSiswaSearch('');

  window.saveOrtu = async function(id = null) {
    const nama = document.getElementById('modal-ortu-nama').value.trim();
    const email = document.getElementById('modal-ortu-email').value.trim();
    const checkboxes = document.querySelectorAll('#siswa-search-results input[type="checkbox"]:checked');
    const siswaIds = Array.from(checkboxes).map(cb => cb.value);
    const saveBtn = document.getElementById('saveOrtuBtn');

    if (!nama || !email || siswaIds.length === 0) {
      Swal.fire('Error', 'Nama, email, dan pilihan siswa wajib diisi.', 'error');
      return;
    }

    saveBtn.disabled = true;
    saveBtn.innerHTML = '<i class="fas fa-spinner fa-pulse"></i> Menyimpan...';

    try {
      if (id) {
        // Update orangtua
        const { error: updateErr } = await supabase
          .from('orangtua')
          .update({ nama, email })
          .eq('id', id);
        if (updateErr) throw updateErr;

        // Update relasi: hapus semua lalu insert baru
        await supabase.from('orangtua_siswa').delete().eq('orangtua_id', id);
        if (siswaIds.length > 0) {
          const inserts = siswaIds.map(siswaId => ({ orangtua_id: id, siswa_id: siswaId }));
          const { error: relasiErr } = await supabase.from('orangtua_siswa').insert(inserts);
          if (relasiErr) throw relasiErr;
        }
        await Swal.fire('Berhasil!', 'Data orangtua diperbarui.', 'success');
      } else {
        // Insert baru
        const { data: newOrtu, error: insertErr } = await supabase
          .from('orangtua')
          .insert([{ nama, email }])
          .select()
          .single();
        if (insertErr) throw insertErr;
        const inserts = siswaIds.map(siswaId => ({ orangtua_id: newOrtu.id, siswa_id: siswaId }));
        const { error: relasiErr } = await supabase.from('orangtua_siswa').insert(inserts);
        if (relasiErr) throw relasiErr;
        await Swal.fire('Berhasil!', 'Akun orangtua ditambahkan.', 'success');
      }
      closeModal();
      renderAdminPage('orangtua'); // refresh halaman
    } catch (err) {
      Swal.fire('Gagal', err.message, 'error');
    } finally {
      saveBtn.disabled = false;
      saveBtn.innerHTML = 'Simpan';
    }
  };
}

function closeModal() {
  const modal = document.getElementById('ortuModal');
  if (modal) modal.remove();
}

// ==================== PROFIL ADMIN ====================
function renderProfilPage(content) {
  // Ambil data admin berdasarkan email
  supabase
    .from('users')
    .select('id, email, nama')
    .eq('email', currentAdminEmail)
    .single()
    .then(({ data: admin, error }) => {
      if (error || !admin) {
        content.innerHTML = '<p class="error">Gagal memuat data profil.</p>';
        return;
      }

      content.innerHTML = `
        <h3><i class="fas fa-user-cog"></i> Profil Admin</h3>
        <div style="max-width:500px;">
          <div class="input-group">
            <i class="fas fa-user"></i>
            <input type="text" id="profil-nama" value="${admin.nama}" placeholder="Nama Lengkap">
          </div>
          <div class="input-group">
            <i class="fas fa-envelope"></i>
            <input type="email" id="profil-email" value="${admin.email}" placeholder="Email">
          </div>
          <hr style="margin:30px 0; border-color:#eee;">
          <h4>Ubah Password</h4>
          <div class="input-group">
            <i class="fas fa-lock"></i>
            <input type="password" id="profil-password-lama" placeholder="Password Lama">
            <i class="fas fa-eye toggle-password" id="togglePasswordLama" style="left:auto;right:16px;"></i>
          </div>
          <div class="input-group">
            <i class="fas fa-lock"></i>
            <input type="password" id="profil-password-baru" placeholder="Password Baru">
            <i class="fas fa-eye toggle-password" id="togglePasswordBaru" style="left:auto;right:16px;"></i>
          </div>
          <div class="input-group">
            <i class="fas fa-lock"></i>
            <input type="password" id="profil-password-konfirmasi" placeholder="Konfirmasi Password Baru">
            <i class="fas fa-eye toggle-password" id="togglePasswordKonfirmasi" style="left:auto;right:16px;"></i>
          </div>
          <button onclick="updateProfil('${admin.id}')" id="updateProfilBtn"><i class="fas fa-save"></i> Simpan Perubahan</button>
        </div>
      `;

      // Toggle password visibility
      document.querySelectorAll('.toggle-password').forEach(btn => {
        btn.addEventListener('click', function() {
          const input = this.previousElementSibling;
          const type = input.getAttribute('type') === 'password' ? 'text' : 'password';
          input.setAttribute('type', type);
          this.classList.toggle('fa-eye');
          this.classList.toggle('fa-eye-slash');
        });
      });
    });
}

window.updateProfil = async function(adminId) {
  const nama = document.getElementById('profil-nama').value.trim();
  const email = document.getElementById('profil-email').value.trim();
  const passwordLama = document.getElementById('profil-password-lama').value;
  const passwordBaru = document.getElementById('profil-password-baru').value;
  const passwordKonfirmasi = document.getElementById('profil-password-konfirmasi').value;
  const btn = document.getElementById('updateProfilBtn');

  if (!nama || !email) {
    Swal.fire('Error', 'Nama dan email wajib diisi.', 'error');
    return;
  }

  // Validasi email format sederhana
  if (!email.includes('@')) {
    Swal.fire('Error', 'Email tidak valid.', 'error');
    return;
  }

  // Jika ada input password, lakukan validasi
  if (passwordLama || passwordBaru || passwordKonfirmasi) {
    if (!passwordLama || !passwordBaru || !passwordKonfirmasi) {
      Swal.fire('Error', 'Jika ingin mengubah password, semua field password harus diisi.', 'error');
      return;
    }
    if (passwordBaru !== passwordKonfirmasi) {
      Swal.fire('Error', 'Password baru dan konfirmasi tidak cocok.', 'error');
      return;
    }
    if (passwordBaru.length < 6) {
      Swal.fire('Error', 'Password baru minimal 6 karakter.', 'error');
      return;
    }
  }

  btn.disabled = true;
  btn.innerHTML = '<i class="fas fa-spinner fa-pulse"></i> Menyimpan...';

  try {
    // Cek apakah email sudah digunakan oleh admin lain (kecuali dirinya sendiri)
    const { data: existing } = await supabase
      .from('users')
      .select('id')
      .eq('email', email)
      .neq('id', adminId)
      .maybeSingle();
    if (existing) {
      throw new Error('Email sudah digunakan oleh admin lain.');
    }

    // Siapkan data update
    const updates = { nama, email };

    // Jika ada perubahan password, verifikasi password lama
    if (passwordLama) {
      // Ambil hash password lama dari database
      const { data: admin } = await supabase
        .from('users')
        .select('password_hash')
        .eq('id', adminId)
        .single();
      if (!admin) throw new Error('Data admin tidak ditemukan.');

      const hashLama = md5(passwordLama);
      if (hashLama !== admin.password_hash) {
        throw new Error('Password lama salah.');
      }

      // Hash password baru
      updates.password_hash = md5(passwordBaru);
    }

    // Update ke database
    const { error } = await supabase
      .from('users')
      .update(updates)
      .eq('id', adminId);
    if (error) throw error;

    // Jika email berubah, perbarui currentAdminEmail
    if (email !== currentAdminEmail) {
      currentAdminEmail = email;
    }

    await Swal.fire({
      icon: 'success',
      title: 'Berhasil',
      text: 'Profil berhasil diperbarui.',
      timer: 1500,
      showConfirmButton: false
    });

    // Refresh halaman profil
    renderAdminPage('profil');
  } catch (err) {
    Swal.fire('Gagal', err.message, 'error');
  } finally {
    btn.disabled = false;
    btn.innerHTML = '<i class="fas fa-save"></i> Simpan Perubahan';
  }
};

// ==================== PANEL ORANGTUA ====================
async function renderOrangtuaPanel(user) {
  const app = document.getElementById('app');
  app.classList.add('orangtua-panel');
  app.classList.remove('admin-panel');
  app.innerHTML = `
    <h2><i class="fas fa-users"></i> Panel Orangtua</h2>
    <p style="margin-bottom: 15px;">Selamat datang, <b>${user.email}</b>! 
      <button class="btn-logout" onclick="logout()" style="width: auto; padding:8px 20px;">
        <i class="fas fa-sign-out-alt"></i> Logout
      </button>
    </p>
    <div class="panel" id="murid-info"><div class="loading">Memuat data...</div></div>
    <div class="panel" id="murid-prestasi"><h3><i class="fas fa-trophy"></i> Prestasi</h3><div class="loading">Memuat prestasi...</div></div>
    <div class="panel" id="murid-pelanggaran"><h3><i class="fas fa-exclamation-triangle"></i> Pelanggaran</h3><div class="loading">Memuat pelanggaran...</div></div>
  `;

  try {
    const { data: ortu } = await supabase
      .from('orangtua')
      .select('id')
      .eq('email', user.email)
      .single();
    if (!ortu) throw new Error('Data orangtua tidak ditemukan');
    const { data: relasi } = await supabase
      .from('orangtua_siswa')
      .select('siswa_id')
      .eq('orangtua_id', ortu.id);
    if (!relasi || relasi.length === 0) {
      document.getElementById('murid-info').innerHTML = '<p class="error">Tidak ada siswa terhubung.</p>';
      return;
    }
    loadMuridInfo(relasi.map(r => r.siswa_id));
  } catch (err) {
    document.getElementById('murid-info').innerHTML = `<p class="error">${err.message}</p>`;
  }
}

async function loadMuridInfo(siswaIds) {
  const infoDiv = document.getElementById('murid-info');
  const prestasiDiv = document.getElementById('murid-prestasi');
  const pelanggaranDiv = document.getElementById('murid-pelanggaran');

  let infoHtml = '';
  let prestasiHtml = '<h3><i class="fas fa-trophy"></i> Prestasi</h3>';
  let pelanggaranHtml = '<h3><i class="fas fa-exclamation-triangle"></i> Pelanggaran</h3>';

  for (const id of siswaIds) {
    const { data: siswa } = await supabase
      .from('students')
      .select('nama_lengkap, kelas, nisn')
      .eq('id', id)
      .single();
    if (siswa) {
      infoHtml += `
        <div class="siswa-card">
          <p><i class="fas fa-id-card"></i> NISN: ${siswa.nisn || '-'}</p>
          <p><i class="fas fa-user"></i> ${siswa.nama_lengkap}</p>
          <p><i class="fas fa-layer-group"></i> Kelas: ${siswa.kelas}</p>
        </div>
      `;
    }

    const { data: prestasi } = await supabase
      .from('prestasi')
      .select('nama_prestasi, tanggal_prestasi')
      .eq('siswa_id', id);
    prestasiHtml += prestasi?.length
      ? `<ul class="list">${prestasi.map(p => `<li><span><i class="fas fa-medal"></i> ${p.nama_prestasi}</span> <span class="date">${p.tanggal_prestasi || '-'}</span></li>`).join('')}</ul>`
      : '<p style="margin-left:15px; color:#718096;">Tidak ada data</p>';

    const { data: pelanggaran } = await supabase
      .from('violations')
      .select('jenis_pelanggaran, tanggal_pelanggaran')
      .eq('student_id', id);
    pelanggaranHtml += pelanggaran?.length
      ? `<ul class="list">${pelanggaran.map(p => `<li><span><i class="fas fa-exclamation-circle"></i> ${p.jenis_pelanggaran}</span> <span class="date">${p.tanggal_pelanggaran || '-'}</span></li>`).join('')}</ul>`
      : '<p style="margin-left:15px; color:#718096;">Tidak ada data</p>';
  }
  infoDiv.innerHTML = infoHtml || '<p class="error">Tidak ada data siswa.</p>';
  prestasiDiv.innerHTML = prestasiHtml;
  pelanggaranDiv.innerHTML = pelanggaranHtml;
}

// Logout
function logout() {
  renderLogin();
}