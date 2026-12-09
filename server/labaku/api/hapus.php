<?php
// POST {id}: hapus data usaha saat pengguna mematikan "Daftarkan usaha saya".
require __DIR__ . '/../inc/db.php';

$m = labaku_masukan();
$id = $m['id'] ?? '';
if (!labaku_id_valid($id)) {
    labaku_json(['galat' => 'ID tidak valid'], 400);
}
try {
    $db = labaku_db();
    $db->prepare('DELETE FROM labaku_usaha WHERE id_pemasangan = ?')->execute([$id]);
    $db->prepare('DELETE FROM labaku_laba WHERE id_pemasangan = ?')->execute([$id]);
} catch (Throwable $e) {
    labaku_json(['galat' => 'Basis data tidak tersedia'], 503);
}
labaku_json(['ok' => true]);
