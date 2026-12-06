<?php
// Koneksi bersama untuk API & admin LabaKu.

// Samakan zona waktu PHP dengan MySQL (SET time_zone '+07:00' di bawah).
date_default_timezone_set('Asia/Jakarta');

function labaku_config(): array
{
    static $c = null;
    if ($c === null) {
        $f = __DIR__ . '/../config.php';
        if (!is_file($f)) {
            http_response_code(500);
            exit('config.php belum dibuat');
        }
        $c = require $f;
    }
    return $c;
}

function labaku_db(): PDO
{
    static $pdo = null;
    if ($pdo === null) {
        $c = labaku_config();
        $pdo = new PDO(
            "mysql:host={$c['db_host']};dbname={$c['db_nama']};charset=utf8mb4",
            $c['db_user'],
            $c['db_pass'],
            [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]
        );
        $pdo->exec("SET time_zone = '+07:00'");
    }
    return $pdo;
}

function labaku_json($data, int $status = 200): void
{
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    echo json_encode($data, JSON_UNESCAPED_UNICODE);
    exit;
}

/** Baca badan JSON permintaan POST. */
function labaku_masukan(int $maks = 4096): array
{
    if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
        labaku_json(['galat' => 'Harus POST'], 405);
    }
    $raw = file_get_contents('php://input', false, null, 0, $maks);
    $m = json_decode((string) $raw, true);
    if (!is_array($m)) {
        labaku_json(['galat' => 'JSON tidak valid'], 400);
    }
    return $m;
}

/** Teks bersih: tanpa tag & spasi berlebih, dipotong ke panjang maksimal. */
function labaku_teks($v, int $maks): string
{
    $s = trim(preg_replace('/\s+/u', ' ', strip_tags((string) $v)));
    return mb_substr($s, 0, $maks);
}

function labaku_id_valid($id): bool
{
    return is_string($id) && preg_match('/^[a-f0-9]{32}$/', $id) === 1;
}
