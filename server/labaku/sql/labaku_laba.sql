-- Ringkasan laba bulanan dari usaha yang MENGIZINKAN (Profil usaha › "Kirim ringkasan laba ke admin").
-- Hanya dibaca halaman admin; tidak pernah dikirim ke pengguna lain (api/info.php tidak menyentuh tabel ini).
-- Aman dijalankan ulang. Database yang sudah mengimpor labaku_pasang.sql cukup jalankan file ini sekali.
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
