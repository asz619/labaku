<?php
// GET: daftar kutipan aktif untuk aplikasi LabaKu.
// Kutipan bertanggal hanya dikirim bila tanggalnya kemarin s.d. 30 hari ke depan.
require __DIR__ . '/../inc/db.php';

try {
    $rows = labaku_db()->query(
        "SELECT teks, sumber, DATE_FORMAT(tanggal, '%Y-%m-%d') AS tanggal
           FROM labaku_kutipan
          WHERE aktif = 1
            AND (tanggal IS NULL OR tanggal BETWEEN CURDATE() - INTERVAL 1 DAY AND CURDATE() + INTERVAL 30 DAY)
          ORDER BY id
          LIMIT 1000"
    )->fetchAll();
} catch (Throwable $e) {
    labaku_json(['galat' => 'Basis data tidak tersedia'], 503);
}

foreach ($rows as &$r) {
    $r['tanggal'] = $r['tanggal'] ?? '';
}
header('Cache-Control: public, max-age=3600');
labaku_json(['kutipan' => $rows]);
