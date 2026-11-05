<?php
// POST {id, nama, jenis, kota}: simpan / perbarui usaha yang memilih mendaftar dari aplikasi LabaKu.
// Tidak menyimpan alamat IP, nomor HP, maupun data keuangan.
require __DIR__ . '/../inc/db.php';

$m = labaku_masukan();
$id = $m['id'] ?? '';
$nama = labaku_teks($m['nama'] ?? '', 100);
if (!labaku_id_valid($id) || $nama === '') {
    labaku_json(['galat' => 'Data tidak lengkap'], 400);
}

try {
    $q = labaku_db()->prepare(
        'INSERT INTO labaku_usaha (id_pemasangan, nama, jenis, kota) VALUES (?, ?, ?, ?)
         ON DUPLICATE KEY UPDATE nama = VALUES(nama), jenis = VALUES(jenis), kota = VALUES(kota)'
    );
    $q->execute([$id, $nama, labaku_teks($m['jenis'] ?? '', 60), labaku_teks($m['kota'] ?? '', 80)]);
} catch (Throwable $e) {
    labaku_json(['galat' => 'Basis data tidak tersedia'], 503);
}
labaku_json(['ok' => true]);
