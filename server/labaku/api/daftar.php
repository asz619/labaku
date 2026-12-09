<?php
// POST {id, nama, jenis, provinsi, kota, deskripsi, wa, tampil}: simpan / perbarui profil usaha
// yang memilih mendaftar dari aplikasi LabaKu. Tidak menyimpan alamat IP.
// Opsional {laba_izin, laba:[{bulan, pendapatan, biaya, laba, transaksi}]}: ringkasan laba bulanan,
// hanya bila pemilik mengizinkan; disimpan di labaku_laba dan HANYA ditampilkan di halaman admin.
require __DIR__ . '/../inc/db.php';

const LK_PROVINSI = [
    'Aceh', 'Sumatera Utara', 'Sumatera Barat', 'Riau', 'Kepulauan Riau', 'Jambi', 'Sumatera Selatan',
    'Kepulauan Bangka Belitung', 'Bengkulu', 'Lampung', 'DKI Jakarta', 'Jawa Barat', 'Banten', 'Jawa Tengah',
    'DI Yogyakarta', 'Jawa Timur', 'Bali', 'Nusa Tenggara Barat', 'Nusa Tenggara Timur', 'Kalimantan Barat',
    'Kalimantan Tengah', 'Kalimantan Selatan', 'Kalimantan Timur', 'Kalimantan Utara', 'Sulawesi Utara',
    'Gorontalo', 'Sulawesi Tengah', 'Sulawesi Barat', 'Sulawesi Selatan', 'Sulawesi Tenggara', 'Maluku',
    'Maluku Utara', 'Papua', 'Papua Barat', 'Papua Barat Daya', 'Papua Selatan', 'Papua Tengah', 'Papua Pegunungan',
];

/** "kab. bogor" / "KOTA  Bandung" → "Bogor" / "Bandung", agar pemetaan per kota tidak terpecah. */
function lk_kota(string $s): string
{
    $s = labaku_teks($s, 80);
    $s = preg_replace('/^(kota|kab\.?|kabupaten)\s+/iu', '', $s);
    return mb_convert_case(mb_strtolower($s), MB_CASE_TITLE, 'UTF-8');
}

/** Nomor WA → 628xxxxxxxx (kosong bila tidak masuk akal). */
function lk_wa(string $s): string
{
    $d = preg_replace('/\D/', '', $s);
    if (str_starts_with($d, '0')) {
        $d = '62' . substr($d, 1);
    } elseif (str_starts_with($d, '8')) {
        $d = '62' . $d;
    }
    return preg_match('/^628\d{7,12}$/', $d) ? $d : '';
}

$m = labaku_masukan(8192);
$id = $m['id'] ?? '';
$nama = labaku_teks($m['nama'] ?? '', 100);
if (!labaku_id_valid($id) || $nama === '') {
    labaku_json(['galat' => 'Data tidak lengkap'], 400);
}
$provinsi = in_array($m['provinsi'] ?? '', LK_PROVINSI, true) ? $m['provinsi'] : '';

try {
    $q = labaku_db()->prepare(
        'INSERT INTO labaku_usaha (id_pemasangan, nama, jenis, provinsi, kota, deskripsi, wa, tampil)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)
         ON DUPLICATE KEY UPDATE nama = VALUES(nama), jenis = VALUES(jenis), provinsi = VALUES(provinsi),
           kota = VALUES(kota), deskripsi = VALUES(deskripsi), wa = VALUES(wa), tampil = VALUES(tampil)'
    );
    $q->execute([
        $id, $nama, labaku_teks($m['jenis'] ?? '', 60), $provinsi, lk_kota((string) ($m['kota'] ?? '')),
        labaku_teks($m['deskripsi'] ?? '', 200), lk_wa((string) ($m['wa'] ?? '')), empty($m['tampil']) ? 0 : 1,
    ]);

    $db = labaku_db();
    if (empty($m['laba_izin'])) {
        // Izin dicabut / tidak diberikan: buang semua ringkasan laba usaha ini.
        $db->prepare('DELETE FROM labaku_laba WHERE id_pemasangan = ?')->execute([$id]);
    } elseif (is_array($m['laba'] ?? null)) {
        $simpan = $db->prepare(
            'REPLACE INTO labaku_laba (id_pemasangan, bulan, pendapatan, biaya, laba, transaksi) VALUES (?, ?, ?, ?, ?, ?)'
        );
        $batas = 1e15; // angka rupiah yang masuk akal
        foreach (array_slice($m['laba'], 0, 12) as $b) {
            if (!is_array($b) || !preg_match('/^20\d\d-(0[1-9]|1[0-2])$/', (string) ($b['bulan'] ?? ''))) {
                continue;
            }
            $angka = [];
            foreach (['pendapatan', 'biaya', 'laba', 'transaksi'] as $k) {
                $v = $b[$k] ?? 0;
                $angka[$k] = is_numeric($v) && abs((float) $v) < $batas ? (int) $v : 0;
            }
            $simpan->execute([$id, $b['bulan'], $angka['pendapatan'], $angka['biaya'], $angka['laba'], max(0, $angka['transaksi'])]);
        }
    }
} catch (Throwable $e) {
    labaku_json(['galat' => 'Basis data tidak tersedia'], 503);
}
labaku_json(['ok' => true]);
