<?php
// Sinkron banyak HP untuk satu usaha (LabaKu Pro).
// Semua permintaan: POST JSON {aksi, ...}. Token perangkat dikirim di badan JSON
// (header Authorization sering dibuang oleh hosting bersama).
require __DIR__ . '/../inc/db.php';

const LK_TABEL = ['dompet', 'kategori', 'transaksi'];
const LK_HURUF = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // tanpa 0/O/1/I agar tidak salah baca

$m = labaku_masukan(2 * 1024 * 1024);
$aksi = (string) ($m['aksi'] ?? '');

function lk_acak(int $n): string
{
    $s = '';
    for ($i = 0; $i < $n; $i++) {
        $s .= LK_HURUF[random_int(0, strlen(LK_HURUF) - 1)];
    }
    return $s;
}

function lk_token_baru(PDO $db, int $bisnis, string $peran, string $nama): string
{
    $token = bin2hex(random_bytes(32));
    $db->prepare('INSERT INTO lk_perangkat (bisnis_id, token_hash, peran, nama, terakhir) VALUES (?, ?, ?, ?, NOW())')
        ->execute([$bisnis, hash('sha256', $token), $peran, labaku_teks($nama, 60)]);
    return $token;
}

/** Perangkat pemilik token; berhenti dengan 401 bila tidak dikenal / dicabut. */
function lk_perangkat(PDO $db, array $m): array
{
    $t = (string) ($m['token'] ?? '');
    $q = $db->prepare(
        'SELECT p.id, p.bisnis_id, p.peran, p.dicabut, b.nama AS nama_usaha, b.pro_sampai
           FROM lk_perangkat p JOIN lk_bisnis b ON b.id = p.bisnis_id WHERE p.token_hash = ?'
    );
    $q->execute([hash('sha256', $t)]);
    $p = $q->fetch();
    if (!$p || $p['dicabut']) {
        labaku_json(['galat' => 'HP ini sudah dikeluarkan dari usaha.', 'kode' => 'dicabut'], 401);
    }
    // HP pemilik yang berlangganan Pro memperpanjang masa sinkron seluruh tim.
    if ($p['peran'] === 'pemilik' && !empty($m['pro'])) {
        $db->prepare('UPDATE lk_bisnis SET pro_sampai = GREATEST(pro_sampai, NOW() + INTERVAL 3 DAY) WHERE id = ?')
            ->execute([$p['bisnis_id']]);
        $p['pro_sampai'] = date('Y-m-d H:i:s', time() + 3 * 86400);
    }
    $db->prepare('UPDATE lk_perangkat SET terakhir = NOW() WHERE id = ?')->execute([$p['id']]);
    return $p;
}

function lk_wajib_pemilik(array $p): void
{
    if ($p['peran'] !== 'pemilik') {
        labaku_json(['galat' => 'Hanya pemilik yang boleh melakukan ini.'], 403);
    }
}

function lk_wajib_pro(array $p): void
{
    if (strtotime($p['pro_sampai']) < time()) {
        labaku_json(['galat' => 'Langganan Pro pemilik usaha sudah berakhir. Sinkron berhenti.', 'kode' => 'pro'], 402);
    }
}

function lk_info(array $p): array
{
    return [
        'peran' => $p['peran'],
        'nama_usaha' => $p['nama_usaha'],
        'pro_sampai' => strtotime($p['pro_sampai']) * 1000,
    ];
}

try {
    $db = labaku_db();

    switch ($aksi) {
        // ---------- Pemilik membuat usaha bersama ----------
        case 'buat':
            $nama = labaku_teks($m['nama_usaha'] ?? '', 100);
            if ($nama === '') {
                labaku_json(['galat' => 'Isi nama usaha dulu.'], 400);
            }
            $pulih = lk_acak(4) . '-' . lk_acak(4) . '-' . lk_acak(4) . '-' . lk_acak(4);
            $db->prepare('INSERT INTO lk_bisnis (nama, pulih_hash, pro_sampai) VALUES (?, ?, NOW() + INTERVAL 3 DAY)')
                ->execute([$nama, hash('sha256', $pulih)]);
            $bisnis = (int) $db->lastInsertId();
            $token = lk_token_baru($db, $bisnis, 'pemilik', (string) ($m['nama_perangkat'] ?? ''));
            labaku_json(['token' => $token, 'kode_pulih' => $pulih, 'peran' => 'pemilik', 'nama_usaha' => $nama]);

        // ---------- HP baru bergabung dengan kode undangan ----------
        case 'gabung':
            $kode = strtoupper(preg_replace('/[^A-Za-z0-9]/', '', (string) ($m['kode'] ?? '')));
            $q = $db->prepare('SELECT u.*, b.nama FROM lk_undangan u JOIN lk_bisnis b ON b.id = u.bisnis_id
                                WHERE u.kode = ? AND u.kedaluwarsa > NOW()');
            $q->execute([$kode]);
            $u = $q->fetch();
            if (!$u) {
                sleep(2); // perlambat tebak-tebakan kode
                labaku_json(['galat' => 'Kode undangan salah atau sudah kedaluwarsa.'], 404);
            }
            $db->prepare('DELETE FROM lk_undangan WHERE kode = ?')->execute([$kode]); // sekali pakai
            $token = lk_token_baru($db, (int) $u['bisnis_id'], $u['peran'], (string) ($m['nama_perangkat'] ?? ''));
            labaku_json(['token' => $token, 'peran' => $u['peran'], 'nama_usaha' => $u['nama']]);

        // ---------- Pemilik kehilangan HP: masuk lagi dengan kode pemulihan ----------
        case 'pulih':
            $kode = strtoupper(preg_replace('/[^A-Za-z0-9]/', '', (string) ($m['kode_pulih'] ?? '')));
            $kode = implode('-', str_split($kode, 4));
            $q = $db->prepare('SELECT id, nama FROM lk_bisnis WHERE pulih_hash = ?');
            $q->execute([hash('sha256', $kode)]);
            $b = $q->fetch();
            if (!$b) {
                sleep(2);
                labaku_json(['galat' => 'Kode pemulihan salah.'], 404);
            }
            $token = lk_token_baru($db, (int) $b['id'], 'pemilik', (string) ($m['nama_perangkat'] ?? ''));
            labaku_json(['token' => $token, 'peran' => 'pemilik', 'nama_usaha' => $b['nama']]);

        // ---------- Pemilik membuat kode undangan (berlaku 24 jam, sekali pakai) ----------
        case 'undang':
            $p = lk_perangkat($db, $m);
            lk_wajib_pemilik($p);
            lk_wajib_pro($p);
            $peran = ($m['peran'] ?? '') === 'pemilik' ? 'pemilik' : 'kasir';
            $db->prepare('DELETE FROM lk_undangan WHERE kedaluwarsa < NOW()')->execute();
            $kode = lk_acak(8);
            $db->prepare('INSERT INTO lk_undangan (kode, bisnis_id, peran, kedaluwarsa) VALUES (?, ?, ?, NOW() + INTERVAL 1 DAY)')
                ->execute([$kode, $p['bisnis_id'], $peran]);
            labaku_json(['kode' => $kode, 'peran' => $peran]);

        // ---------- Daftar HP dalam usaha ----------
        case 'perangkat':
            $p = lk_perangkat($db, $m);
            lk_wajib_pemilik($p);
            $q = $db->prepare('SELECT id, nama, peran, DATE_FORMAT(terakhir, "%Y-%m-%dT%H:%i:%s") AS terakhir
                                 FROM lk_perangkat WHERE bisnis_id = ? AND dicabut = 0 ORDER BY id');
            $q->execute([$p['bisnis_id']]);
            $daftar = $q->fetchAll();
            foreach ($daftar as &$d) {
                $d['id'] = (int) $d['id'];
                $d['ini'] = $d['id'] === (int) $p['id'];
            }
            labaku_json(['perangkat' => $daftar] + lk_info($p));

        case 'cabut':
            $p = lk_perangkat($db, $m);
            lk_wajib_pemilik($p);
            $db->prepare('UPDATE lk_perangkat SET dicabut = 1 WHERE id = ? AND bisnis_id = ?')
                ->execute([(int) ($m['id'] ?? 0), $p['bisnis_id']]);
            labaku_json(['ok' => true]);

        case 'keluar':
            $p = lk_perangkat($db, $m);
            $db->prepare('UPDATE lk_perangkat SET dicabut = 1 WHERE id = ?')->execute([$p['id']]);
            labaku_json(['ok' => true]);

        case 'hapus_usaha':
            // Pemilik menghapus usaha bersama beserta SEMUA data keuangannya dari server.
            // Data di masing-masing HP tidak disentuh; HP lain otomatis terputus (token tidak berlaku).
            $p = lk_perangkat($db, $m);
            lk_wajib_pemilik($p);
            $b = $p['bisnis_id'];
            $db->beginTransaction();
            foreach (['lk_data', 'lk_undangan', 'lk_perangkat'] as $t) {
                $db->prepare("DELETE FROM $t WHERE bisnis_id = ?")->execute([$b]);
            }
            $db->prepare('DELETE FROM lk_bisnis WHERE id = ?')->execute([$b]);
            $db->commit();
            labaku_json(['ok' => true]);

        case 'ganti_nama':
            $p = lk_perangkat($db, $m);
            lk_wajib_pemilik($p);
            $nama = labaku_teks($m['nama_usaha'] ?? '', 100);
            if ($nama !== '') {
                $db->prepare('UPDATE lk_bisnis SET nama = ? WHERE id = ?')->execute([$nama, $p['bisnis_id']]);
            }
            labaku_json(['ok' => true]);

        // ---------- Kirim perubahan dari HP ----------
        case 'dorong':
            $p = lk_perangkat($db, $m);
            lk_wajib_pro($p);
            $baris = $m['baris'] ?? [];
            if (!is_array($baris) || count($baris) > 1000) {
                labaku_json(['galat' => 'Paket terlalu besar'], 400);
            }
            $db->beginTransaction();
            // Kunci baris usaha: dorongan dari beberapa HP diproses bergiliran, sehingga nomor versi
            // tersimpan berurutan dan tidak ada perubahan yang terlewat saat HP lain menarik.
            $db->prepare('SELECT id FROM lk_bisnis WHERE id = ? FOR UPDATE')->execute([$p['bisnis_id']]);
            $q = $db->prepare('REPLACE INTO lk_data (bisnis_id, tabel, uid, isi, hapus, perangkat_id) VALUES (?, ?, ?, ?, ?, ?)');
            $n = 0;
            foreach ($baris as $b) {
                $tabel = (string) ($b['tabel'] ?? '');
                $uid = (string) ($b['uid'] ?? '');
                if (!in_array($tabel, LK_TABEL, true) || !preg_match('/^[a-f0-9]{32}$/', $uid)) {
                    continue;
                }
                // Kasir hanya boleh mengubah transaksi, bukan dompet / kategori.
                if ($p['peran'] === 'kasir' && $tabel !== 'transaksi') {
                    continue;
                }
                $hapus = empty($b['hapus']) ? 0 : 1;
                $isi = $hapus ? '' : json_encode($b['isi'] ?? new stdClass(), JSON_UNESCAPED_UNICODE);
                if (strlen($isi) > 4000) {
                    continue;
                }
                $q->execute([$p['bisnis_id'], $tabel, $uid, $isi, $hapus, $p['id']]);
                $n++;
            }
            $db->commit();
            labaku_json(['ok' => true, 'diterima' => $n] + lk_info($p));

        // ---------- Ambil perubahan dari HP lain ----------
        case 'tarik':
            $p = lk_perangkat($db, $m);
            lk_wajib_pro($p);
            $sejak = max(0, (int) ($m['sejak'] ?? 0));
            $q = $db->prepare('SELECT versi, tabel, uid, isi, hapus FROM lk_data
                                WHERE bisnis_id = ? AND versi > ? ORDER BY versi LIMIT 1001');
            $q->execute([$p['bisnis_id'], $sejak]);
            $rows = $q->fetchAll();
            $lagi = count($rows) > 1000;
            $rows = array_slice($rows, 0, 1000);
            $keluar = [];
            foreach ($rows as $r) {
                $keluar[] = [
                    'versi' => (int) $r['versi'],
                    'tabel' => $r['tabel'],
                    'uid' => $r['uid'],
                    'hapus' => (int) $r['hapus'],
                    'isi' => $r['hapus'] ? null : json_decode($r['isi'], true),
                ];
            }
            labaku_json(['baris' => $keluar, 'lagi' => $lagi] + lk_info($p));

        default:
            labaku_json(['galat' => 'Aksi tidak dikenal'], 400);
    }
} catch (Throwable $e) {
    if (isset($db) && $db->inTransaction()) {
        $db->rollBack();
    }
    labaku_json(['galat' => 'Server sedang bermasalah, coba lagi nanti.'], 503);
}
