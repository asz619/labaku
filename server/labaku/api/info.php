<?php
// GET: fitur "Info Usaha" di aplikasi LabaKu.
//   ?ringkas=1                       → jumlah usaha, sebaran per jenis & provinsi (+ per kota bila ?provinsi=)
//   ?provinsi=&kota=&jenis=&cari=&hal= → daftar kartu usaha yang mengizinkan tampil (50 per halaman)
// Statistik menghitung semua usaha terdaftar (tanpa nama); daftar hanya yang memilih tampil.
require __DIR__ . '/../inc/db.php';

$provinsi = labaku_teks($_GET['provinsi'] ?? '', 40);
$kota = labaku_teks($_GET['kota'] ?? '', 80);
$jenis = labaku_teks($_GET['jenis'] ?? '', 60);
$cari = labaku_teks($_GET['cari'] ?? '', 60);
$hal = max(0, (int) ($_GET['hal'] ?? 0));

try {
    $db = labaku_db();
    $hasil = [];

    if (!empty($_GET['ringkas'])) {
        $hasil['total'] = (int) $db->query('SELECT COUNT(*) FROM labaku_usaha WHERE disembunyikan = 0')->fetchColumn();
        $hasil['baru_30_hari'] = (int) $db->query(
            'SELECT COUNT(*) FROM labaku_usaha WHERE disembunyikan = 0 AND pertama >= NOW() - INTERVAL 30 DAY'
        )->fetchColumn();
        $hasil['per_jenis'] = $db->query(
            "SELECT jenis AS label, COUNT(*) AS n FROM labaku_usaha
              WHERE disembunyikan = 0 AND jenis <> '' GROUP BY jenis ORDER BY n DESC LIMIT 12"
        )->fetchAll();
        $hasil['per_provinsi'] = $db->query(
            "SELECT provinsi AS label, COUNT(*) AS n FROM labaku_usaha
              WHERE disembunyikan = 0 AND provinsi <> '' GROUP BY provinsi ORDER BY n DESC LIMIT 40"
        )->fetchAll();
        if ($provinsi !== '') {
            $q = $db->prepare(
                "SELECT kota AS label, COUNT(*) AS n FROM labaku_usaha
                  WHERE disembunyikan = 0 AND provinsi = ? AND kota <> '' GROUP BY kota ORDER BY n DESC LIMIT 30"
            );
            $q->execute([$provinsi]);
            $hasil['per_kota'] = $q->fetchAll();
        }
        foreach (['per_jenis', 'per_provinsi', 'per_kota'] as $k) {
            foreach ($hasil[$k] ?? [] as $i => $r) {
                $hasil[$k][$i]['n'] = (int) $r['n'];
            }
        }
    }

    $w = ['tampil = 1', 'disembunyikan = 0'];
    $a = [];
    foreach (['provinsi' => $provinsi, 'kota' => $kota, 'jenis' => $jenis] as $kolom => $nilai) {
        if ($nilai !== '') {
            $w[] = "$kolom = ?";
            $a[] = $nilai;
        }
    }
    if ($cari !== '') {
        $w[] = '(nama LIKE ? OR deskripsi LIKE ?)';
        $pola = '%' . addcslashes($cari, '%_\\') . '%';
        array_push($a, $pola, $pola);
    }
    $q = $db->prepare(
        'SELECT no, nama, jenis, provinsi, kota, deskripsi, wa FROM labaku_usaha WHERE ' . implode(' AND ', $w) .
        ' ORDER BY terakhir DESC LIMIT 51 OFFSET ' . ($hal * 50)
    );
    $q->execute($a);
    $rows = $q->fetchAll();
    $hasil['lagi'] = count($rows) > 50;
    $hasil['usaha'] = array_map(function ($r) {
        $r['no'] = (int) $r['no'];
        return $r;
    }, array_slice($rows, 0, 50));
} catch (Throwable $e) {
    labaku_json(['galat' => 'Basis data tidak tersedia'], 503);
}

header('Cache-Control: public, max-age=300');
labaku_json($hasil);
