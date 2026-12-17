# Changelog - School Class Progress (SCP) Mobile

Seluruh perubahan penting pada aplikasi mobile **SCP SMK Negeri 1 Bantul** dicatat pada dokumen ini mengikuti skema Semantic Versioning (`MAJOR.MINOR.PATCH+BUILD`).

## [1.3.0+6] - 17 Desember 2026

### Ditambahkan
- **Dukungan Penuh Role Pembimbing Industri (DUDI):** Akun Pembimbing Industri kini masuk ke antarmuka khusus dengan 4 tab navigasi (`Beranda`, `Jurnal`, `Siswa PKL`, `Profil`).
- **Beranda Pembimbing Industri:** Menampilkan banner prioritas antrean jurnal menunggu validasi, ringkasan kehadiran PKL harian (`Hadir`, `Izin`, `Sakit`), progres validasi jurnal dan penilaian Raport PKL, daftar antrean jurnal terbaru, serta informasi DUDI binaan.
- **Validasi Jurnal PKL:** Filter status (`Menunggu`, `Semua`, `Disetujui`, `Perlu Revisi`), pencarian siswa atau uraian kegiatan, filter DUDI (jika mengelola lebih dari 1 instansi), pratinjau detail dan foto on-demand terautentikasi, aksi **Setujui** / **Minta Revisi** dengan konfirmasi, serta pagination.
- **Daftar Siswa PKL & Penilaian Raport PKL (Kurikulum Merdeka):** Daftar siswa binaan dengan rekap kehadiran jurnal, filter status penilaian, serta formulir penilaian 5 Tujuan Pembelajaran (TP 1 sampai TP 5, skor 0 hingga 100) dengan perhitungan nilai akhir dan predikat otomatis secara realtime.
- **Integrasi REST API `/api/industry/*`:** Sinkronisasi penuh dengan backend Laravel (`dashboard`, `journals`, `validate`, `placements`, `assessment`).

### Diperbaiki
- Header Beranda Pembimbing Industri dan halaman Profil kini menyembunyikan tanda `-` saat akun tidak memiliki nomor identitas (NIP/NISN) dan menampilkan `@username` pada profil.
- Kartu status error (`DataErrorCard`) kini tampil penuh (`double.infinity`) sejajar dengan kartu konten lainnya.

---

## [1.2.0+5] - 14 Desember 2026

### Ditambahkan
- Unduhan bukti foto jurnal dan perizinan melalui endpoint terautentikasi `/api/media`.
- Pagination 5 data per halaman pada seluruh layar riwayat (Jurnal PKL, Jurnal Mengajar, Kehadiran, dan Perizinan).
- Sinkronisasi otomatis pengajuan Surat Izin/Sakit siswa PKL ke Jurnal PKL dan Dashboard PKL.

### Diperbaiki
- Isolasi data Wali Kelas / Guru BK, sinkronisasi jadwal & putaran aktif, pesan validasi spesifik, serta pemulihan kamera realtime setelah hapus/ambil ulang foto.

---

## [1.1.0+4] - 7 Desember 2026

### Ditambahkan
- Modul Jurnal PKL khusus siswa Kelas XII terintegrasi dengan Kalender Akademik.
- Penonaktifan jadwal KBM kelas PKL secara otomatis dan pengecualian jurnal bagi guru pengajar.
- Pengingat harian Jurnal PKL dengan batas waktu pengisian H+1.

---

## [1.0.2+3] - 2026

### Diperbaiki
- Penyempurnaan stabilitas autentikasi token, fitur Remember Me, dan standardisasi header layar.

---

## [1.0.1+2] - 2026

### Ditambahkan
- Validasi status pengisian jurnal mengajar tatap muka, pencegahan entri ganda, pemilihan otomatis jadwal belum diisi, dan upload foto kamera realtime multipart.

---

## [1.0.0+1] - 2026

### Ditambahkan
- Rilis perdana multi-role (Siswa, Guru, Wali Kelas, Guru BK) terintegrasi dengan REST API Laravel Sanctum.
