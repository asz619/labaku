<?php
// POST {id, no, alasan}: laporkan kartu usaha di Info Usaha (palsu, penipuan, tidak pantas).
// Satu HP hanya bisa melapor sekali per usaha. 3 pelapor berbeda → disembunyikan otomatis,
// lalu admin memeriksa (bisa ditampilkan lagi).
require __DIR__ . '/../inc/db.php';

const LK_BATAS_LAPORAN = 3;

$m = labaku_masukan();
$id = $m['id'] ?? '';
$no = (int) ($m['no'] ?? 0);
if (!labaku_id_valid($id) || $no <= 0) {
    labaku_json(['galat' => 'Data tidak lengkap'], 400);
}

try {
    $db = labaku_db();
    $db->prepare('INSERT IGNORE INTO labaku_laporan (usaha_no, pelapor, alasan) VALUES (?, ?, ?)')
        ->execute([$no, hash('sha256', $id), labaku_teks($m['alasan'] ?? '', 200)]);
    $q = $db->prepare('SELECT COUNT(*) FROM labaku_laporan WHERE usaha_no = ?');
    $q->execute([$no]);
    if ((int) $q->fetchColumn() >= LK_BATAS_LAPORAN) {
        $db->prepare('UPDATE labaku_usaha SET disembunyikan = 1 WHERE no = ?')->execute([$no]);
    }
} catch (Throwable $e) {
    labaku_json(['galat' => 'Basis data tidak tersedia'], 503);
}
labaku_json(['ok' => true]);
