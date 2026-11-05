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
