-- LabaKu: tabel untuk kutipan harian & daftar usaha.
-- Aman dijalankan berulang (hanya CREATE TABLE IF NOT EXISTS, tanpa DROP/TRUNCATE).
-- Tidak menyentuh tabel Pengawalan. Paling rapi: buat database terpisah di cPanel
-- (mis. uqfoctte_labaku) lalu impor berkas ini lewat phpMyAdmin.

CREATE TABLE IF NOT EXISTS labaku_kutipan (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  teks VARCHAR(400) NOT NULL,
  sumber VARCHAR(120) NOT NULL DEFAULT '',
  tanggal DATE NULL COMMENT 'Isi bila kutipan wajib tampil di tanggal itu',
  aktif TINYINT(1) NOT NULL DEFAULT 1,
  dibuat DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY ix_tanggal (tanggal)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Profil usaha yang dikirim aplikasi atas izin pengguna.
-- id_pemasangan = rahasia milik HP (untuk ubah/hapus), TIDAK pernah ditampilkan.
-- no = nomor publik untuk kartu di fitur Info Usaha.
CREATE TABLE IF NOT EXISTS labaku_usaha (
  id_pemasangan CHAR(32) NOT NULL COMMENT 'Kode acak dari aplikasi, bukan ID HP',
  no INT UNSIGNED NOT NULL AUTO_INCREMENT,
  nama VARCHAR(100) NOT NULL,
  jenis VARCHAR(60) NOT NULL DEFAULT '',
  provinsi VARCHAR(40) NOT NULL DEFAULT '',
  kota VARCHAR(80) NOT NULL DEFAULT '',
  deskripsi VARCHAR(200) NOT NULL DEFAULT '',
  wa VARCHAR(20) NOT NULL DEFAULT '' COMMENT 'Hanya bila pemilik mengizinkan tampil',
  tampil TINYINT(1) NOT NULL DEFAULT 0 COMMENT 'Izin tampil di Info Usaha',
  disembunyikan TINYINT(1) NOT NULL DEFAULT 0 COMMENT 'Oleh admin / banyak laporan',
  pertama DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  terakhir DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id_pemasangan),
  UNIQUE KEY ux_no (no),
  KEY ix_wilayah (provinsi, kota),
  KEY ix_terakhir (terakhir)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Ringkasan laba bulanan (hanya untuk admin, atas izin pemilik).
CREATE TABLE IF NOT EXISTS labaku_laba (
  id_pemasangan CHAR(32) NOT NULL,
  bulan CHAR(7) NOT NULL COMMENT 'YYYY-MM',
  pendapatan BIGINT NOT NULL DEFAULT 0,
  biaya BIGINT NOT NULL DEFAULT 0 COMMENT 'HPP + operasional',
  laba BIGINT NOT NULL DEFAULT 0 COMMENT 'Laba bersih',
  transaksi INT UNSIGNED NOT NULL DEFAULT 0,
  diperbarui DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id_pemasangan, bulan),
  KEY ix_bulan (bulan)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Laporan pengguna atas kartu usaha (palsu, tidak pantas, penipuan).
CREATE TABLE IF NOT EXISTS labaku_laporan (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  usaha_no INT UNSIGNED NOT NULL,
  pelapor CHAR(64) NOT NULL COMMENT 'SHA-256 id pemasangan pelapor',
  alasan VARCHAR(200) NOT NULL DEFAULT '',
  dibuat DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY ux_sekali (usaha_no, pelapor)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------- Sinkron banyak HP (LabaKu Pro) ----------------
-- Satu usaha (bisnis) bisa dipakai beberapa HP: pemilik & kasir.

CREATE TABLE IF NOT EXISTS lk_bisnis (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  nama VARCHAR(100) NOT NULL,
  pulih_hash CHAR(64) NOT NULL COMMENT 'SHA-256 kode pemulihan pemilik',
  pro_sampai DATETIME NOT NULL COMMENT 'Diperpanjang tiap HP pemilik ber-Pro tersambung',
  dibuat DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS lk_perangkat (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  bisnis_id INT UNSIGNED NOT NULL,
  token_hash CHAR(64) NOT NULL,
  peran VARCHAR(10) NOT NULL COMMENT 'pemilik / kasir',
  nama VARCHAR(60) NOT NULL DEFAULT '',
  dicabut TINYINT(1) NOT NULL DEFAULT 0,
  dibuat DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  terakhir DATETIME NULL,
  PRIMARY KEY (id),
  UNIQUE KEY ux_token (token_hash),
  KEY ix_bisnis (bisnis_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS lk_undangan (
  kode CHAR(8) NOT NULL,
  bisnis_id INT UNSIGNED NOT NULL,
  peran VARCHAR(10) NOT NULL,
  kedaluwarsa DATETIME NOT NULL,
  PRIMARY KEY (kode)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Setiap perubahan mendapat nomor versi baru; HP menarik "semua versi > yang terakhir saya punya".
CREATE TABLE IF NOT EXISTS lk_data (
  versi BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  bisnis_id INT UNSIGNED NOT NULL,
  tabel VARCHAR(10) NOT NULL COMMENT 'dompet / kategori / transaksi',
  uid CHAR(32) NOT NULL,
  isi TEXT NOT NULL,
  hapus TINYINT(1) NOT NULL DEFAULT 0,
  perangkat_id INT UNSIGNED NOT NULL DEFAULT 0,
  PRIMARY KEY (versi),
  UNIQUE KEY ux_baris (bisnis_id, tabel, uid),
  KEY ix_tarik (bisnis_id, versi)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
