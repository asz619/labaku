-- HANYA untuk database yang SUDAH mengimpor labaku_pasang.sql versi lama
-- (sebelum ada fitur Info Usaha). Jalankan sekali. Database baru cukup labaku_pasang.sql.
ALTER TABLE labaku_usaha
  ADD COLUMN no INT UNSIGNED NOT NULL AUTO_INCREMENT AFTER id_pemasangan,
  ADD UNIQUE KEY ux_no (no),
  ADD COLUMN provinsi VARCHAR(40) NOT NULL DEFAULT '' AFTER jenis,
  ADD COLUMN deskripsi VARCHAR(200) NOT NULL DEFAULT '' AFTER kota,
  ADD COLUMN wa VARCHAR(20) NOT NULL DEFAULT '' AFTER deskripsi,
  ADD COLUMN tampil TINYINT(1) NOT NULL DEFAULT 0 AFTER wa,
  ADD COLUMN disembunyikan TINYINT(1) NOT NULL DEFAULT 0 AFTER tampil,
  ADD KEY ix_wilayah (provinsi, kota);

CREATE TABLE IF NOT EXISTS labaku_laporan (
  id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  usaha_no INT UNSIGNED NOT NULL,
  pelapor CHAR(64) NOT NULL,
  alasan VARCHAR(200) NOT NULL DEFAULT '',
  dibuat DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY ux_sekali (usaha_no, pelapor)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
