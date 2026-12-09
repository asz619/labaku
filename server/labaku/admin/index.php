<?php
// Admin LabaKu: kelola kutipan harian & lihat usaha yang mendaftar.
require __DIR__ . '/../inc/db.php';

session_name('labaku_admin');
session_set_cookie_params(['httponly' => true, 'samesite' => 'Strict', 'secure' => !empty($_SERVER['HTTPS'])]);
session_start();

$c = labaku_config();
function e($s): string { return htmlspecialchars((string) $s, ENT_QUOTES, 'UTF-8'); }

// ---------- Penyiapan sandi pertama kali ----------
if (empty($c['admin_hash'])) {
    $hash = '';
    if ($_SERVER['REQUEST_METHOD'] === 'POST' && strlen($_POST['sandi'] ?? '') >= 8) {
        $hash = password_hash($_POST['sandi'], PASSWORD_DEFAULT);
    }
    ?><!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
    <title>Siapkan admin LabaKu</title>
    <body style="font-family:system-ui;max-width:560px;margin:40px auto;padding:0 16px">
    <h2>Siapkan sandi admin</h2>
    <?php if ($hash): ?>
      <p>Salin baris ini ke <code>config.php</code> pada <code>'admin_hash'</code>, lalu muat ulang halaman:</p>
      <textarea readonly style="width:100%;height:70px"><?= e($hash) ?></textarea>
    <?php else: ?>
      <form method="post"><input type="password" name="sandi" minlength="8" required placeholder="Sandi min. 8 karakter" style="padding:8px;width:70%">
      <button>Buat hash</button></form>
    <?php endif ?>
    </body><?php
    exit;
}

// ---------- Masuk / keluar ----------
if (isset($_GET['keluar'])) {
    session_destroy();
    header('Location: ./');
    exit;
}
if (empty($_SESSION['masuk'])) {
    $galat = '';
    if ($_SERVER['REQUEST_METHOD'] === 'POST') {
        if (password_verify($_POST['sandi'] ?? '', $c['admin_hash'])) {
            session_regenerate_id(true);
            $_SESSION['masuk'] = true;
            $_SESSION['token'] = bin2hex(random_bytes(16));
            header('Location: ./');
            exit;
        }
        sleep(1);
        $galat = 'Sandi salah';
    }
    ?><!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
    <title>Admin LabaKu</title>
    <body style="font-family:system-ui;max-width:360px;margin:80px auto;padding:0 16px">
    <h2>Admin LabaKu</h2><p style="color:#b91c1c"><?= e($galat) ?></p>
    <form method="post"><input type="password" name="sandi" required autofocus placeholder="Sandi" style="padding:10px;width:100%;box-sizing:border-box">
    <button style="margin-top:10px;padding:10px;width:100%">Masuk</button></form></body><?php
    exit;
}

$db = labaku_db();
$tab = ($_GET['tab'] ?? 'kutipan') === 'usaha' ? 'usaha' : 'kutipan';

$bulanIni = date('Y-m');
$bulanLalu = date('Y-m', strtotime(date('Y-m-01') . ' -1 month'));
function rp($n): string
{
    return ($n < 0 ? '-' : '') . 'Rp' . number_format(abs((int) $n), 0, ',', '.');
}
// Laba bulan ini & bulan lalu tiap usaha (hanya yang mengizinkan kirim ringkasan laba).
$sqlLaba = "SELECT u.*, a.pendapatan p1, a.laba l1, b.pendapatan p2, b.laba l2
    FROM labaku_usaha u
    LEFT JOIN labaku_laba a ON a.id_pemasangan = u.id_pemasangan AND a.bulan = '$bulanIni'
    LEFT JOIN labaku_laba b ON b.id_pemasangan = u.id_pemasangan AND b.bulan = '$bulanLalu'";

// ---------- Unduh CSV usaha ----------
if ($tab === 'usaha' && isset($_GET['csv'])) {
    header('Content-Type: text/csv; charset=utf-8');
    header('Content-Disposition: attachment; filename="labaku-usaha-' . date('Ymd') . '.csv"');
    $o = fopen('php://output', 'w');
    fwrite($o, "\xEF\xBB\xBF");
    fputcsv($o, ['No', 'Nama usaha', 'Jenis', 'Provinsi', 'Kota', 'Deskripsi', 'WA', 'Tampil di Info', 'Disembunyikan', 'Pertama daftar', 'Terakhir diperbarui',
        "Pendapatan $bulanIni", "Laba $bulanIni", "Pendapatan $bulanLalu", "Laba $bulanLalu"], ';');
    foreach ($db->query($sqlLaba . ' ORDER BY u.pertama DESC') as $r) {
        fputcsv($o, [$r['no'], $r['nama'], $r['jenis'], $r['provinsi'], $r['kota'], $r['deskripsi'], $r['wa'],
            $r['tampil'], $r['disembunyikan'], $r['pertama'], $r['terakhir'], $r['p1'], $r['l1'], $r['p2'], $r['l2']], ';');
    }
    exit;
}

// ---------- Aksi kutipan ----------
$pesan = '';
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    if (!hash_equals($_SESSION['token'] ?? '', $_POST['token'] ?? '')) {
        http_response_code(400);
        exit('Token tidak valid, muat ulang halaman.');
    }
    $aksi = $_POST['aksi'] ?? '';
    if ($aksi === 'tambah') {
        $baris = array_filter(array_map('trim', explode("\n", (string) ($_POST['teks'] ?? ''))));
        $sumber = labaku_teks($_POST['sumber'] ?? '', 120);
        $tgl = preg_match('/^\d{4}-\d{2}-\d{2}$/', $_POST['tanggal'] ?? '') ? $_POST['tanggal'] : null;
        $q = $db->prepare('INSERT INTO labaku_kutipan (teks, sumber, tanggal) VALUES (?, ?, ?)');
        foreach ($baris as $t) {
            $q->execute([labaku_teks($t, 400), $sumber, $tgl]);
        }
        $pesan = count($baris) . ' kutipan ditambahkan.';
    } elseif ($aksi === 'saklar') {
        $db->prepare('UPDATE labaku_kutipan SET aktif = 1 - aktif WHERE id = ?')->execute([(int) $_POST['id']]);
    } elseif ($aksi === 'sembunyi') {
        $db->prepare('UPDATE labaku_usaha SET disembunyikan = 1 - disembunyikan WHERE no = ?')->execute([(int) $_POST['no']]);
        $pesan = 'Status tampil usaha diubah.';
    } elseif ($aksi === 'hapus_laporan') {
        $db->prepare('DELETE FROM labaku_laporan WHERE usaha_no = ?')->execute([(int) $_POST['no']]);
        $db->prepare('UPDATE labaku_usaha SET disembunyikan = 0 WHERE no = ?')->execute([(int) $_POST['no']]);
        $pesan = 'Laporan dibersihkan, usaha ditampilkan lagi.';
    } elseif ($aksi === 'hapus') {
        $db->prepare('DELETE FROM labaku_kutipan WHERE id = ?')->execute([(int) $_POST['id']]);
        $pesan = 'Kutipan dihapus.';
    }
}
$token = e($_SESSION['token']);
?><!doctype html>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Admin LabaKu</title>
<style>
  body{font-family:system-ui,sans-serif;margin:0;background:#f5f7fb;color:#16213a}
  header{background:#1d4ed8;color:#fff;padding:12px 16px;display:flex;gap:16px;align-items:center;flex-wrap:wrap}
  header a{color:#fff;text-decoration:none;opacity:.8}header a.on{opacity:1;font-weight:700;border-bottom:2px solid #fff}
  main{max-width:960px;margin:0 auto;padding:16px}
  .kotak{background:#fff;border:1px solid #dde3ef;border-radius:10px;padding:16px;margin-bottom:16px}
  table{width:100%;border-collapse:collapse;font-size:14px}th,td{padding:8px;border-bottom:1px solid #eef1f7;text-align:left;vertical-align:top}
  textarea,input{font:inherit;padding:8px;border:1px solid #cfd6e4;border-radius:6px;box-sizing:border-box}
  textarea{width:100%;height:110px}button{font:inherit;padding:6px 12px;border-radius:6px;border:1px solid #1d4ed8;background:#1d4ed8;color:#fff;cursor:pointer}
  button.ringan{background:#fff;color:#1d4ed8}button.bahaya{background:#fff;color:#b91c1c;border-color:#b91c1c}
  .redup{color:#5b6785}.mati{opacity:.45}.gulir{overflow-x:auto}
</style>
<header>
  <strong>Admin LabaKu</strong>
  <a href="?tab=kutipan" class="<?= $tab === 'kutipan' ? 'on' : '' ?>">Kutipan harian</a>
  <a href="?tab=usaha" class="<?= $tab === 'usaha' ? 'on' : '' ?>">Usaha terdaftar</a>
  <span style="flex:1"></span><a href="?keluar=1">Keluar</a>
</header>
<main>
<?php if ($pesan): ?><p class="kotak" style="background:#e2f5e8"><?= e($pesan) ?></p><?php endif ?>

<?php if ($tab === 'kutipan'): ?>
  <div class="kotak">
    <h3 style="margin-top:0">Tambah kutipan</h3>
    <p class="redup">Satu baris = satu kutipan. Aplikasi sudah punya ±200 kutipan bawaan; kutipan di sini ikut digilir.
      Isi tanggal bila kutipan harus tampil di hari tertentu (mis. 1 Ramadan, 17 Agustus).
      Hindari kutipan berhak cipta yang panjang.</p>
    <form method="post">
      <input type="hidden" name="token" value="<?= $token ?>"><input type="hidden" name="aksi" value="tambah">
      <textarea name="teks" required placeholder="Tulis kutipan…"></textarea>
      <div style="display:flex;gap:8px;flex-wrap:wrap;margin-top:8px">
        <input name="sumber" placeholder="Sumber (boleh kosong)" style="flex:1;min-width:180px">
        <input type="date" name="tanggal" title="Tanggal tampil (boleh kosong)">
        <button>Simpan</button>
      </div>
    </form>
  </div>
  <div class="kotak gulir">
    <table>
      <tr><th>Kutipan</th><th>Tanggal</th><th></th></tr>
      <?php foreach ($db->query('SELECT * FROM labaku_kutipan ORDER BY id DESC LIMIT 500') as $k): ?>
        <tr class="<?= $k['aktif'] ? '' : 'mati' ?>">
          <td>“<?= e($k['teks']) ?>”<?php if ($k['sumber'] !== ''): ?><br><small class="redup">— <?= e($k['sumber']) ?></small><?php endif ?></td>
          <td><?= e($k['tanggal'] ?? 'digilir') ?></td>
          <td style="white-space:nowrap">
            <form method="post" style="display:inline"><input type="hidden" name="token" value="<?= $token ?>">
              <input type="hidden" name="id" value="<?= (int) $k['id'] ?>"><input type="hidden" name="aksi" value="saklar">
              <button class="ringan"><?= $k['aktif'] ? 'Nonaktifkan' : 'Aktifkan' ?></button></form>
            <form method="post" style="display:inline" onsubmit="return confirm('Hapus kutipan ini?')"><input type="hidden" name="token" value="<?= $token ?>">
              <input type="hidden" name="id" value="<?= (int) $k['id'] ?>"><input type="hidden" name="aksi" value="hapus">
              <button class="bahaya">Hapus</button></form>
          </td>
        </tr>
      <?php endforeach ?>
    </table>
  </div>

<?php else:
    $total = (int) $db->query('SELECT COUNT(*) FROM labaku_usaha')->fetchColumn();
    $baru = (int) $db->query('SELECT COUNT(*) FROM labaku_usaha WHERE pertama >= CURDATE() - INTERVAL 30 DAY')->fetchColumn();
    $dilapor = $db->query('SELECT u.no, u.nama, u.kota, u.disembunyikan, COUNT(l.id) n,
        GROUP_CONCAT(NULLIF(l.alasan, "") SEPARATOR " | ") alasan
        FROM labaku_laporan l JOIN labaku_usaha u ON u.no = l.usaha_no GROUP BY u.no ORDER BY n DESC LIMIT 100')->fetchAll();
    $perJenis = $db->query("SELECT IF(jenis = '', '(tidak diisi)', jenis) j, COUNT(*) n FROM labaku_usaha GROUP BY j ORDER BY n DESC")->fetchAll();
    $ringLaba = $db->query("SELECT COUNT(*) n, SUM(l.pendapatan) p, SUM(l.laba) l, SUM(l.laba < 0) rugi
        FROM labaku_laba l JOIN labaku_usaha u ON u.id_pemasangan = l.id_pemasangan WHERE l.bulan = '$bulanLalu'")->fetch();
    $labaJenis = $db->query("SELECT IF(u.jenis = '', '(tidak diisi)', u.jenis) j, COUNT(*) n, AVG(l.laba) rata,
        AVG(IF(l.pendapatan > 0, l.laba / l.pendapatan * 100, NULL)) margin
        FROM labaku_laba l JOIN labaku_usaha u ON u.id_pemasangan = l.id_pemasangan
        WHERE l.bulan = '$bulanLalu' GROUP BY j ORDER BY n DESC")->fetchAll();
?>
  <div class="kotak" style="display:flex;gap:24px;flex-wrap:wrap;align-items:center">
    <div><div class="redup">Total usaha terdaftar</div><div style="font-size:28px;font-weight:700"><?= $total ?></div></div>
    <div><div class="redup">Baru 30 hari terakhir</div><div style="font-size:28px;font-weight:700"><?= $baru ?></div></div>
    <span style="flex:1"></span>
    <a href="?tab=usaha&csv=1"><button class="ringan" type="button">Unduh CSV</button></a>
  </div>
  <div class="kotak">
    <h3 style="margin-top:0">Per jenis usaha</h3>
    <?php foreach ($perJenis as $r): ?><div><?= e($r['j']) ?>: <strong><?= (int) $r['n'] ?></strong></div><?php endforeach ?>
  </div>
  <div class="kotak gulir">
    <h3 style="margin-top:0">Laba usaha — <?= e($bulanLalu) ?> (bulan penuh terakhir)</h3>
    <p class="redup">Hanya dari usaha yang mengizinkan "Kirim ringkasan laba ke admin". Rahasia: tidak pernah ditampilkan ke pengguna lain.</p>
    <?php if ((int) $ringLaba['n'] === 0): ?>
      <p>Belum ada data.</p>
    <?php else: ?>
      <div style="display:flex;gap:24px;flex-wrap:wrap">
        <div><div class="redup">Usaha melapor</div><strong><?= (int) $ringLaba['n'] ?></strong></div>
        <div><div class="redup">Total pendapatan</div><strong><?= rp($ringLaba['p']) ?></strong></div>
        <div><div class="redup">Total laba bersih</div><strong><?= rp($ringLaba['l']) ?></strong></div>
        <div><div class="redup">Rata-rata laba</div><strong><?= rp($ringLaba['l'] / $ringLaba['n']) ?></strong></div>
        <div><div class="redup">Usaha rugi</div><strong><?= (int) $ringLaba['rugi'] ?></strong></div>
      </div>
      <table style="margin-top:12px">
        <tr><th>Jenis</th><th>Usaha</th><th>Rata-rata laba</th><th>Rata-rata margin</th></tr>
        <?php foreach ($labaJenis as $r): ?>
          <tr><td><?= e($r['j']) ?></td><td><?= (int) $r['n'] ?></td><td><?= rp($r['rata']) ?></td>
            <td><?= $r['margin'] === null ? '–' : number_format((float) $r['margin'], 1, ',', '.') . '%' ?></td></tr>
        <?php endforeach ?>
      </table>
    <?php endif ?>
  </div>
  <?php if ($dilapor): ?>
  <div class="kotak gulir" style="border-color:#f59e0b">
    <h3 style="margin-top:0">Dilaporkan pengguna</h3>
    <p class="redup">3 pelapor berbeda → otomatis disembunyikan dari Info Usaha. Periksa lalu putuskan.</p>
    <table>
      <tr><th>Usaha</th><th>Laporan</th><th>Alasan</th><th></th></tr>
      <?php foreach ($dilapor as $r): ?>
        <tr class="<?= $r['disembunyikan'] ? 'mati' : '' ?>">
          <td>#<?= (int) $r['no'] ?> <?= e($r['nama']) ?><br><small class="redup"><?= e($r['kota']) ?></small></td>
          <td><?= (int) $r['n'] ?></td><td><small><?= e($r['alasan'] ?? '') ?></small></td>
          <td style="white-space:nowrap">
            <form method="post" style="display:inline"><input type="hidden" name="token" value="<?= $token ?>">
              <input type="hidden" name="no" value="<?= (int) $r['no'] ?>"><input type="hidden" name="aksi" value="hapus_laporan">
              <button class="ringan">Aman, tampilkan</button></form>
            <?php if (!$r['disembunyikan']): ?>
            <form method="post" style="display:inline"><input type="hidden" name="token" value="<?= $token ?>">
              <input type="hidden" name="no" value="<?= (int) $r['no'] ?>"><input type="hidden" name="aksi" value="sembunyi">
              <button class="bahaya">Sembunyikan</button></form>
            <?php endif ?>
          </td>
        </tr>
      <?php endforeach ?>
    </table>
  </div>
  <?php endif ?>
  <div class="kotak gulir">
    <p class="redup" style="margin-top:0">Usaha yang memilih mendaftar di aplikasi. Kolom "Info" = pemilik mengizinkan kartunya dilihat pengguna lain. Kolom laba hanya terlihat di sini ("–" = pemilik tidak mengizinkan / belum ada transaksi).</p>
    <table>
      <tr><th>Nama usaha</th><th>Jenis</th><th>Wilayah</th><th>Info</th><th>Laba <?= e($bulanIni) ?><br><small class="redup">berjalan</small></th><th>Laba <?= e($bulanLalu) ?></th><th>Daftar</th><th></th></tr>
      <?php foreach ($db->query($sqlLaba . ' ORDER BY u.pertama DESC LIMIT 1000') as $u): ?>
        <tr class="<?= $u['disembunyikan'] ? 'mati' : '' ?>">
          <td>#<?= (int) $u['no'] ?> <?= e($u['nama']) ?>
            <?php if ($u['deskripsi'] !== ''): ?><br><small class="redup"><?= e($u['deskripsi']) ?></small><?php endif ?>
            <?php if ($u['wa'] !== ''): ?><br><small>WA <?= e($u['wa']) ?></small><?php endif ?></td>
          <td><?= e($u['jenis']) ?></td>
          <td><?= e($u['kota']) ?><br><small class="redup"><?= e($u['provinsi']) ?></small></td>
          <td><?= $u['tampil'] ? '✔' : '–' ?></td>
          <?php foreach ([['p1', 'l1'], ['p2', 'l2']] as [$p, $l]): ?>
            <td style="white-space:nowrap"><?php if ($u[$l] === null): ?><span class="redup">–</span><?php else: ?>
              <strong style="color:<?= $u[$l] < 0 ? '#dc2626' : '#15803d' ?>"><?= rp($u[$l]) ?></strong>
              <br><small class="redup">omzet <?= rp($u[$p]) ?></small><?php endif ?></td>
          <?php endforeach ?>
          <td><?= e(date('d M Y', strtotime($u['pertama']))) ?></td>
          <td><form method="post"><input type="hidden" name="token" value="<?= $token ?>">
            <input type="hidden" name="no" value="<?= (int) $u['no'] ?>"><input type="hidden" name="aksi" value="sembunyi">
            <button class="<?= $u['disembunyikan'] ? 'ringan' : 'bahaya' ?>"><?= $u['disembunyikan'] ? 'Tampilkan' : 'Sembunyikan' ?></button></form></td>
        </tr>
      <?php endforeach ?>
    </table>
  </div>
<?php endif ?>
</main>
