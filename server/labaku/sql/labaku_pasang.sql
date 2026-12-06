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

CREATE TABLE IF NOT EXISTS labaku_usaha (
  id_pemasangan CHAR(32) NOT NULL COMMENT 'Kode acak dari aplikasi, bukan ID HP',
  nama VARCHAR(100) NOT NULL,
  jenis VARCHAR(60) NOT NULL DEFAULT '',
  kota VARCHAR(80) NOT NULL DEFAULT '',
  pertama DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  terakhir DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id_pemasangan),
  KEY ix_terakhir (terakhir)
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
