import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'pengaturan.dart';

/// Jenis transaksi.
class Jenis {
  static const masuk = 'masuk';
  static const keluar = 'keluar';
  static const pindah = 'pindah'; // pindah dana antar dompet, tidak memengaruhi laba
}

/// Kelompok kategori menentukan letaknya di laporan laba rugi.
class Kelompok {
  static const pendapatan = 'pendapatan'; // uang masuk dari usaha
  static const hpp = 'hpp'; // belanja bahan / barang dagangan (modal barang)
  static const operasional = 'operasional'; // biaya menjalankan usaha
  static const nonLaba = 'nonlaba'; // modal, pinjaman, ambil pribadi: bukan laba / rugi

  static String label(String k) => switch (k) {
        pendapatan => 'Pendapatan usaha',
        hpp => 'Modal barang / bahan (HPP)',
        operasional => 'Biaya operasional',
        _ => 'Bukan laba-rugi (modal, pinjaman, pribadi)',
      };
}

class Dompet {
  int? id;
  String nama;
  int saldoAwal;
  bool arsip;
  int saldo; // dihitung

  Dompet({this.id, required this.nama, this.saldoAwal = 0, this.arsip = false, this.saldo = 0});

  factory Dompet.dariMap(Map<String, Object?> m) => Dompet(
        id: m['id'] as int?,
        nama: (m['nama'] ?? '') as String,
        saldoAwal: ((m['saldo_awal'] ?? 0) as num).toInt(),
        arsip: (m['arsip'] ?? 0) == 1,
        saldo: ((m['saldo'] ?? m['saldo_awal'] ?? 0) as num).toInt(),
      );

  Map<String, Object?> keMap() => {
        if (id != null) 'id': id,
        'nama': nama.trim(),
        'saldo_awal': saldoAwal,
        'arsip': arsip ? 1 : 0,
      };
}

class Kategori {
  int? id;
  String nama;
  String emoji;
  String jenis; // masuk / keluar
  String kelompok;
  bool arsip;

  Kategori({
    this.id,
    required this.nama,
    this.emoji = '🏷️',
    required this.jenis,
    required this.kelompok,
    this.arsip = false,
  });

  factory Kategori.dariMap(Map<String, Object?> m) => Kategori(
        id: m['id'] as int?,
        nama: (m['nama'] ?? '') as String,
        emoji: (m['emoji'] ?? '🏷️') as String,
        jenis: (m['jenis'] ?? Jenis.keluar) as String,
        kelompok: (m['kelompok'] ?? Kelompok.operasional) as String,
        arsip: (m['arsip'] ?? 0) == 1,
      );

  Map<String, Object?> keMap() => {
        if (id != null) 'id': id,
        'nama': nama.trim(),
        'emoji': emoji,
        'jenis': jenis,
        'kelompok': kelompok,
        'arsip': arsip ? 1 : 0,
      };
}

class Transaksi {
  int? id;
  DateTime tanggal;
  String jenis;
  int jumlah;
  int? kategoriId;
  int dompetId;
  int? dompetTujuanId;
  String catatan;

  Transaksi({
    this.id,
    required this.tanggal,
    required this.jenis,
    required this.jumlah,
    this.kategoriId,
    required this.dompetId,
    this.dompetTujuanId,
    this.catatan = '',
  });

  factory Transaksi.dariMap(Map<String, Object?> m) => Transaksi(
        id: m['id'] as int?,
        tanggal: DateTime.parse(m['tanggal'] as String),
        jenis: m['jenis'] as String,
        jumlah: ((m['jumlah'] ?? 0) as num).toInt(),
        kategoriId: m['kategori_id'] as int?,
        dompetId: m['dompet_id'] as int,
        dompetTujuanId: m['dompet_tujuan_id'] as int?,
        catatan: (m['catatan'] ?? '') as String,
      );

  Map<String, Object?> keMap() => {
        if (id != null) 'id': id,
        'tanggal': tanggal.toIso8601String(),
        'jenis': jenis,
        'jumlah': jumlah,
        'kategori_id': jenis == Jenis.pindah ? null : kategoriId,
        'dompet_id': dompetId,
        'dompet_tujuan_id': jenis == Jenis.pindah ? dompetTujuanId : null,
        'catatan': catatan.trim(),
      };
}

class BarisKategori {
  final Kategori kategori;
  final int total;
  final int jumlahTransaksi;
  BarisKategori(this.kategori, this.total, this.jumlahTransaksi);
}

class LabaRugi {
  final List<BarisKategori> rincian;
  LabaRugi(this.rincian);

  int _jumlah(String kelompok, String jenis) => rincian
      .where((b) => b.kategori.kelompok == kelompok && b.kategori.jenis == jenis)
      .fold(0, (a, b) => a + b.total);

  /// Pendapatan usaha. Kategori pengeluaran yang dikelompokkan "pendapatan" (mis. retur) mengurangi.
  int get pendapatan => _jumlah(Kelompok.pendapatan, Jenis.masuk) - _jumlah(Kelompok.pendapatan, Jenis.keluar);
  int get hpp => _jumlah(Kelompok.hpp, Jenis.keluar) - _jumlah(Kelompok.hpp, Jenis.masuk);
  int get operasional =>
      _jumlah(Kelompok.operasional, Jenis.keluar) - _jumlah(Kelompok.operasional, Jenis.masuk);
  int get labaKotor => pendapatan - hpp;
  int get labaBersih => labaKotor - operasional;
  int get nonLabaMasuk => _jumlah(Kelompok.nonLaba, Jenis.masuk);
  int get nonLabaKeluar => _jumlah(Kelompok.nonLaba, Jenis.keluar);

  int get totalMasuk => rincian.where((b) => b.kategori.jenis == Jenis.masuk).fold(0, (a, b) => a + b.total);
  int get totalKeluar => rincian.where((b) => b.kategori.jenis == Jenis.keluar).fold(0, (a, b) => a + b.total);

  /// Persentase laba bersih terhadap pendapatan (margin).
  double? get margin => pendapatan <= 0 ? null : labaBersih / pendapatan * 100;

  List<BarisKategori> kelompok(String k) =>
      rincian.where((b) => b.kategori.kelompok == k).toList()..sort((a, b) => b.total.compareTo(a.total));
}

/// Pergerakan satu dompet dalam satu periode.
class BarisDompet {
  final Dompet dompet;
  final int awal, masuk, keluar, pindahMasuk, pindahKeluar;
  BarisDompet(this.dompet, this.awal, this.masuk, this.keluar, this.pindahMasuk, this.pindahKeluar);
  int get akhir => awal + masuk - keluar + pindahMasuk - pindahKeluar;
  bool get adaGerak => awal != 0 || masuk != 0 || keluar != 0 || pindahMasuk != 0 || pindahKeluar != 0;
}

/// Laporan arus kas: dari mana uang datang, ke mana uang pergi, berapa sisa di tiap dompet.
class ArusKas {
  final List<BarisDompet> dompet;
  final LabaRugi lr; // rincian per kategori (untuk bagian modal / pinjaman / pribadi)
  ArusKas(this.dompet, this.lr);

  int _jumlah(int Function(BarisDompet) f) => dompet.fold(0, (a, b) => a + f(b));
  int get awal => _jumlah((b) => b.awal);
  int get akhir => _jumlah((b) => b.akhir);
  int get masuk => _jumlah((b) => b.masuk);
  int get keluar => _jumlah((b) => b.keluar);
  int get totalPindah => _jumlah((b) => b.pindahKeluar);

  int get nonLabaMasuk => lr.nonLabaMasuk;
  int get nonLabaKeluar => lr.nonLabaKeluar;

  /// Uang masuk/keluar dari kegiatan usaha (termasuk transaksi tanpa kategori).
  int get penerimaanUsaha => masuk - nonLabaMasuk;
  int get pembayaranUsaha => keluar - nonLabaKeluar;
  int get arusUsaha => penerimaanUsaha - pembayaranUsaha;
  int get arusNonLaba => nonLabaMasuk - nonLabaKeluar;
  int get perubahan => akhir - awal;
}

class Db {
  static late Database _db;

  /// Naik setiap ada perubahan data, agar layar menyegarkan diri.
  static final berubah = ValueNotifier<int>(0);
  static void _ubah() => berubah.value++;

  /// Salinan di memori agar daftar transaksi bisa menampilkan nama kategori / dompet.
  static Map<int, Kategori> kategori = {};
  static Map<int, Dompet> dompet = {};

  /// Dipanggil setiap kali pengguna mengubah data di HP ini (dipakai Sinkron untuk mengirim).
  static void Function()? setelahUbahLokal;

  static const tabelSinkron = ['dompet', 'kategori', 'transaksi'];

  /// Kode unik baris, sama di semua HP satu usaha (32 huruf heksadesimal).
  static String uidBaru() {
    final r = Random.secure();
    return List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }

  /// Penanda "belum terkirim": waktu perubahan terakhir (0 = sudah terkirim / tidak perlu dikirim).
  static int get _kini => DateTime.now().microsecondsSinceEpoch;

  static Future<void> init() async {
    _db = await openDatabase(
      p.join(await getDatabasesPath(), 'labaku.db'),
      version: 2,
      onCreate: (db, v) async {
        await db.execute('''CREATE TABLE dompet(
          id INTEGER PRIMARY KEY AUTOINCREMENT, nama TEXT NOT NULL,
          saldo_awal INTEGER NOT NULL DEFAULT 0, arsip INTEGER NOT NULL DEFAULT 0)''');
        await db.execute('''CREATE TABLE kategori(
          id INTEGER PRIMARY KEY AUTOINCREMENT, nama TEXT NOT NULL, emoji TEXT,
          jenis TEXT NOT NULL, kelompok TEXT NOT NULL, arsip INTEGER NOT NULL DEFAULT 0)''');
        await db.execute('''CREATE TABLE transaksi(
          id INTEGER PRIMARY KEY AUTOINCREMENT, tanggal TEXT NOT NULL, jenis TEXT NOT NULL,
          jumlah INTEGER NOT NULL, kategori_id INTEGER, dompet_id INTEGER NOT NULL,
          dompet_tujuan_id INTEGER, catatan TEXT)''');
        await db.execute('CREATE INDEX ix_trx_tgl ON transaksi(tanggal)');
        await _tambahKolomSinkron(db);
        await _isiAwal(db);
      },
      onUpgrade: (db, lama, baru) async {
        if (lama < 2) await _tambahKolomSinkron(db);
      },
    );
    await muatUlang();
  }

  /// Versi 2: kolom uid & kotor untuk sinkron banyak HP, serta catatan baris yang dihapus.
  static Future<void> _tambahKolomSinkron(Database db) async {
    for (final t in tabelSinkron) {
      await db.execute('ALTER TABLE $t ADD COLUMN uid TEXT');
      await db.execute('ALTER TABLE $t ADD COLUMN kotor INTEGER NOT NULL DEFAULT 0');
      for (final r in await db.query(t, columns: ['id'])) {
        await db.update(t, {'uid': uidBaru()}, where: 'id = ?', whereArgs: [r['id']]);
      }
      await db.execute('CREATE UNIQUE INDEX ux_${t}_uid ON $t(uid)');
    }
    await db.execute('CREATE TABLE terhapus(tabel TEXT NOT NULL, uid TEXT NOT NULL)');
  }

  /// Simpan baris (baru / ubah) sambil menandainya untuk dikirim.
  static Future<void> _tulis(DatabaseExecutor db, String tabel, int? id, Map<String, Object?> isi) async {
    final m = {...isi, 'kotor': _kini}..remove('id');
    if (id == null) {
      await db.insert(tabel, {...m, 'uid': uidBaru()});
    } else {
      await db.update(tabel, m, where: 'id = ?', whereArgs: [id]);
    }
  }

  /// Hapus baris; bila sinkron aktif, catat uid-nya agar HP lain ikut menghapus.
  static Future<void> _hapus(String tabel, int id) async {
    final r = await _db.query(tabel, columns: ['uid'], where: 'id = ?', whereArgs: [id]);
    if (Pengaturan.sinkronToken.isNotEmpty && r.isNotEmpty && r.first['uid'] != null) {
      await _db.insert('terhapus', {'tabel': tabel, 'uid': r.first['uid']});
    }
    await _db.delete(tabel, where: 'id = ?', whereArgs: [id]);
  }

  static Future<void> _selesaiLokal() async {
    await _selesai();
    setelahUbahLokal?.call();
  }

  static const kategoriBawaan = <(String, String, String, String)>[
    ('Penjualan', '🛒', Jenis.masuk, Kelompok.pendapatan),
    ('Jasa / pesanan', '🧰', Jenis.masuk, Kelompok.pendapatan),
    ('Pendapatan lain', '➕', Jenis.masuk, Kelompok.pendapatan),
    ('Tambah modal', '💼', Jenis.masuk, Kelompok.nonLaba),
    ('Pinjaman diterima', '🏦', Jenis.masuk, Kelompok.nonLaba),
    ('Belanja stok / bahan', '📦', Jenis.keluar, Kelompok.hpp),
    ('Gaji karyawan', '👷', Jenis.keluar, Kelompok.operasional),
    ('Sewa tempat', '🏠', Jenis.keluar, Kelompok.operasional),
    ('Listrik & air', '💡', Jenis.keluar, Kelompok.operasional),
    ('Ongkir & transport', '🚚', Jenis.keluar, Kelompok.operasional),
    ('Pulsa & internet', '📶', Jenis.keluar, Kelompok.operasional),
    ('Iklan & promosi', '📣', Jenis.keluar, Kelompok.operasional),
    ('Peralatan & perawatan', '🔧', Jenis.keluar, Kelompok.operasional),
    ('Biaya admin & pajak', '🧾', Jenis.keluar, Kelompok.operasional),
    ('Biaya lain', '💸', Jenis.keluar, Kelompok.operasional),
    ('Ambil untuk pribadi', '👛', Jenis.keluar, Kelompok.nonLaba),
    ('Bayar cicilan pinjaman', '🏦', Jenis.keluar, Kelompok.nonLaba),
  ];

  static Future<void> _isiAwal(DatabaseExecutor db) async {
    await _tulis(db, 'dompet', null, Dompet(nama: 'Kas / Tunai').keMap());
    for (final k in kategoriBawaan) {
      await _tulis(db, 'kategori', null, Kategori(nama: k.$1, emoji: k.$2, jenis: k.$3, kelompok: k.$4).keMap());
    }
  }

  static Future<void> muatUlang() async {
    kategori = {
      for (final m in await _db.query('kategori', orderBy: 'id')) m['id'] as int: Kategori.dariMap(m)
    };
    dompet = {for (final d in await semuaDompet(denganArsip: true)) d.id!: d};
  }

  static Future<void> _selesai() async {
    await muatUlang();
    _ubah();
  }

  // ---------------- Dompet ----------------

  static const _sqlSaldo = '''
    SELECT d.*, d.saldo_awal
      + COALESCE((SELECT SUM(jumlah) FROM transaksi WHERE dompet_id = d.id AND jenis = 'masuk'), 0)
      - COALESCE((SELECT SUM(jumlah) FROM transaksi WHERE dompet_id = d.id AND jenis IN ('keluar','pindah')), 0)
      + COALESCE((SELECT SUM(jumlah) FROM transaksi WHERE dompet_tujuan_id = d.id AND jenis = 'pindah'), 0)
      AS saldo
    FROM dompet d''';

  static Future<List<Dompet>> semuaDompet({bool denganArsip = false}) async {
    final rows = await _db.rawQuery('$_sqlSaldo ${denganArsip ? '' : 'WHERE d.arsip = 0'} ORDER BY d.id');
    return rows.map(Dompet.dariMap).toList();
  }

  static List<Dompet> get dompetAktif => dompet.values.where((d) => !d.arsip).toList();
  static int get totalSaldo => dompetAktif.fold(0, (a, d) => a + d.saldo);

  static Future<void> simpanDompet(Dompet d) async {
    await _tulis(_db, 'dompet', d.id, d.keMap());
    await _selesaiLokal();
  }

  /// Hapus bila belum dipakai; bila sudah ada transaksi, dompet diarsipkan (riwayat tetap utuh).
  static Future<bool> hapusDompet(Dompet d) async {
    final n = Sqflite.firstIntValue(await _db.rawQuery(
            'SELECT COUNT(*) FROM transaksi WHERE dompet_id = ? OR dompet_tujuan_id = ?', [d.id, d.id])) ??
        0;
    if (n == 0) {
      await _hapus('dompet', d.id!);
    } else {
      await _db.update('dompet', {'arsip': 1, 'kotor': _kini}, where: 'id = ?', whereArgs: [d.id]);
    }
    await _selesaiLokal();
    return n == 0;
  }

  // ---------------- Kategori ----------------

  static List<Kategori> kategoriJenis(String jenis) =>
      kategori.values.where((k) => k.jenis == jenis && !k.arsip).toList();

  static Future<void> simpanKategori(Kategori k) async {
    await _tulis(_db, 'kategori', k.id, k.keMap());
    await _selesaiLokal();
  }

  static Future<bool> hapusKategori(Kategori k) async {
    final n = Sqflite.firstIntValue(
            await _db.rawQuery('SELECT COUNT(*) FROM transaksi WHERE kategori_id = ?', [k.id])) ??
        0;
    if (n == 0) {
      await _hapus('kategori', k.id!);
    } else {
      await _db.update('kategori', {'arsip': 1, 'kotor': _kini}, where: 'id = ?', whereArgs: [k.id]);
    }
    await _selesaiLokal();
    return n == 0;
  }

  // ---------------- Transaksi ----------------

  static Future<void> simpanTransaksi(Transaksi t) async {
    await _tulis(_db, 'transaksi', t.id, t.keMap());
    await _selesaiLokal();
  }

  static Future<void> hapusTransaksi(int id) async {
    await _hapus('transaksi', id);
    await _selesaiLokal();
  }

  /// Transaksi dalam rentang [dari, sampai), terbaru di atas.
  static Future<List<Transaksi>> transaksiAntara(DateTime dari, DateTime sampai,
      {String cari = '', String? jenis, int? dompetId, int? kategoriId, int? batas}) async {
    final w = <String>['tanggal >= ?', 'tanggal < ?'];
    final a = <Object?>[dari.toIso8601String(), sampai.toIso8601String()];
    if (jenis != null) {
      w.add('jenis = ?');
      a.add(jenis);
    }
    if (dompetId != null) {
      w.add('(dompet_id = ? OR dompet_tujuan_id = ?)');
      a.addAll([dompetId, dompetId]);
    }
    if (kategoriId != null) {
      w.add('kategori_id = ?');
      a.add(kategoriId);
    }
    var rows = (await _db.query('transaksi',
            where: w.join(' AND '), whereArgs: a, orderBy: 'tanggal DESC, id DESC', limit: batas))
        .map(Transaksi.dariMap)
        .toList();
    final q = cari.trim().toLowerCase();
    if (q.isNotEmpty) {
      rows = rows
          .where((t) =>
              t.catatan.toLowerCase().contains(q) ||
              (kategori[t.kategoriId]?.nama.toLowerCase().contains(q) ?? false) ||
              '${t.jumlah}'.contains(q.replaceAll('.', '')))
          .toList();
    }
    return rows;
  }

  static Future<int> jumlahTransaksi() async =>
      Sqflite.firstIntValue(await _db.rawQuery('SELECT COUNT(*) FROM transaksi')) ?? 0;

  static Future<LabaRugi> labaRugi(DateTime dari, DateTime sampai) async {
    final rows = await _db.rawQuery('''
      SELECT kategori_id, SUM(jumlah) AS total, COUNT(*) AS n FROM transaksi
      WHERE jenis != 'pindah' AND tanggal >= ? AND tanggal < ? GROUP BY kategori_id''',
        [dari.toIso8601String(), sampai.toIso8601String()]);
    final hasil = <BarisKategori>[];
    for (final r in rows) {
      final k = kategori[r['kategori_id']];
      if (k == null) continue;
      hasil.add(BarisKategori(k, ((r['total'] ?? 0) as num).toInt(), ((r['n'] ?? 0) as num).toInt()));
    }
    return LabaRugi(hasil);
  }

  /// Arus kas periode [dari, sampai): saldo awal, masuk, keluar, pindah, saldo akhir per dompet.
  static Future<ArusKas> arusKas(DateTime dari, DateTime sampai) async {
    final a = dari.toIso8601String(), b = sampai.toIso8601String();
    final awal = <int, int>{};
    void tambah(Map<int, int> m, Object? id, Object? n) {
      if (id is int) m[id] = (m[id] ?? 0) + ((n as num?)?.toInt() ?? 0);
    }

    // Saldo sebelum periode = saldo awal dompet + semua gerakan sebelum tanggal [dari].
    for (final r in await _db.rawQuery('''
        SELECT dompet_id AS d, SUM(CASE WHEN jenis = 'masuk' THEN jumlah ELSE -jumlah END) AS n
          FROM transaksi WHERE tanggal < ? GROUP BY dompet_id
        UNION ALL
        SELECT dompet_tujuan_id, SUM(jumlah) FROM transaksi
          WHERE jenis = 'pindah' AND tanggal < ? GROUP BY dompet_tujuan_id''', [a, a])) {
      tambah(awal, r['d'], r['n']);
    }
    final masuk = <int, int>{}, keluar = <int, int>{}, pindahKeluar = <int, int>{}, pindahMasuk = <int, int>{};
    for (final r in await _db.rawQuery('''
        SELECT dompet_id AS d, jenis, SUM(jumlah) AS n FROM transaksi
          WHERE tanggal >= ? AND tanggal < ? GROUP BY dompet_id, jenis''', [a, b])) {
      tambah(switch (r['jenis']) { Jenis.masuk => masuk, Jenis.keluar => keluar, _ => pindahKeluar }, r['d'], r['n']);
    }
    for (final r in await _db.rawQuery('''
        SELECT dompet_tujuan_id AS d, SUM(jumlah) AS n FROM transaksi
          WHERE jenis = 'pindah' AND tanggal >= ? AND tanggal < ? GROUP BY dompet_tujuan_id''', [a, b])) {
      tambah(pindahMasuk, r['d'], r['n']);
    }
    final baris = [
      for (final d in dompet.values)
        BarisDompet(d, d.saldoAwal + (awal[d.id] ?? 0), masuk[d.id] ?? 0, keluar[d.id] ?? 0,
            pindahMasuk[d.id] ?? 0, pindahKeluar[d.id] ?? 0),
    ].where((x) => !x.dompet.arsip || x.adaGerak).toList();
    return ArusKas(baris, await labaRugi(dari, sampai));
  }

  /// Laba rugi tiap bulan, untuk grafik (urut lama → baru).
  static Future<List<(DateTime, LabaRugi)>> perBulan(DateTime bulanTerakhir, int jumlahBulan) async {
    final out = <(DateTime, LabaRugi)>[];
    for (var i = jumlahBulan - 1; i >= 0; i--) {
      final b = DateTime(bulanTerakhir.year, bulanTerakhir.month - i);
      out.add((b, await labaRugi(b, DateTime(b.year, b.month + 1))));
    }
    return out;
  }

  // ---------------- Cadangan ----------------

  static Future<Map<String, dynamic>> eksporData() async => {
        'dompet': await _db.query('dompet'),
        'kategori': await _db.query('kategori'),
        'transaksi': await _db.query('transaksi'),
      };

  /// Ganti seluruh data dengan isi cadangan (dalam satu transaksi database: gagal = tidak berubah).
  static Future<void> imporData(Map<String, dynamic> m) async {
    List<Map<String, Object?>> daftar(String k) =>
        ((m[k] as List?) ?? const []).map((e) => Map<String, Object?>.from(e as Map)).toList();
    final d = daftar('dompet'), k = daftar('kategori'), t = daftar('transaksi');
    if (d.isEmpty) throw const FormatException('Cadangan tidak berisi dompet.');
    // Cadangan lama (sebelum ada sinkron) belum punya uid: beri uid baru.
    Map<String, Object?> rapikan(Map<String, Object?> r) =>
        {...r, 'uid': r['uid'] ?? uidBaru(), 'kotor': _kini};
    await _db.transaction((tx) async {
      await tx.delete('transaksi');
      await tx.delete('kategori');
      await tx.delete('dompet');
      await tx.delete('terhapus');
      for (final r in d) {
        await tx.insert('dompet', rapikan(r));
      }
      for (final r in k) {
        await tx.insert('kategori', rapikan(r));
      }
      for (final r in t) {
        await tx.insert('transaksi', rapikan(r));
      }
    });
    await _selesai();
  }

  // ---------------- Sinkron banyak HP ----------------

  static Future<Map<int, String>> _petaUid(DatabaseExecutor db, String tabel) async => {
        for (final r in await db.query(tabel, columns: ['id', 'uid'])) r['id'] as int: r['uid'] as String,
      };

  /// Perubahan yang belum terkirim (paling banyak [batas] baris).
  /// Setiap baris: {tabel, uid, isi, hapus, kotor}. [hanyaTransaksi] untuk HP kasir.
  static Future<List<Map<String, Object?>>> barisKotor({int batas = 500, bool hanyaTransaksi = false}) async {
    final out = <Map<String, Object?>>[];
    for (final r in await _db.query('terhapus', limit: batas)) {
      if (hanyaTransaksi && r['tabel'] != 'transaksi') continue;
      out.add({'tabel': r['tabel'], 'uid': r['uid'], 'hapus': 1, 'kotor': -1});
    }
    final uidDompet = await _petaUid(_db, 'dompet');
    final uidKategori = await _petaUid(_db, 'kategori');
    for (final tabel in hanyaTransaksi ? const ['transaksi'] : tabelSinkron) {
      if (out.length >= batas) break;
      final rows = await _db.query(tabel, where: 'kotor != 0', orderBy: 'id', limit: batas - out.length);
      for (final r in rows) {
        final Map<String, Object?> isi = switch (tabel) {
          'dompet' => {'nama': r['nama'], 'saldo_awal': r['saldo_awal'], 'arsip': r['arsip']},
          'kategori' => {
              'nama': r['nama'],
              'emoji': r['emoji'],
              'jenis': r['jenis'],
              'kelompok': r['kelompok'],
              'arsip': r['arsip'],
            },
          _ => {
              'tanggal': r['tanggal'],
              'jenis': r['jenis'],
              'jumlah': r['jumlah'],
              'kategori': uidKategori[r['kategori_id']],
              'dompet': uidDompet[r['dompet_id']],
              'dompet_tujuan': uidDompet[r['dompet_tujuan_id']],
              'catatan': r['catatan'] ?? '',
            },
        };
        out.add({'tabel': tabel, 'uid': r['uid'], 'isi': isi, 'hapus': 0, 'kotor': r['kotor']});
      }
    }
    return out;
  }

  /// Tandai baris sudah terkirim — kecuali yang diubah lagi selama pengiriman berlangsung.
  static Future<void> tandaiTerkirim(List<Map<String, Object?>> baris, {bool kasir = false}) async {
    await _db.transaction((tx) async {
      for (final b in baris) {
        if (b['hapus'] == 1) {
          await tx.delete('terhapus', where: 'tabel = ? AND uid = ?', whereArgs: [b['tabel'], b['uid']]);
        } else {
          await tx.update(b['tabel'] as String, {'kotor': 0},
              where: 'uid = ? AND kotor = ?', whereArgs: [b['uid'], b['kotor']]);
        }
      }
      // HP kasir tidak boleh mengubah dompet / kategori: jangan biarkan menghalangi data dari pemilik.
      if (kasir) {
        await tx.update('dompet', {'kotor': 0});
        await tx.update('kategori', {'kotor': 0});
        await tx.delete('terhapus', where: "tabel != 'transaksi'");
      }
    });
  }

  /// Terapkan perubahan dari HP lain (urut versi). Perubahan lokal yang belum terkirim didahulukan.
  static Future<void> terapkan(List<Map<String, dynamic>> baris) async {
    if (baris.isEmpty) return;
    await _db.transaction((tx) async {
      final uidDompet = (await _petaUid(tx, 'dompet')).map((k, v) => MapEntry(v, k));
      final uidKategori = (await _petaUid(tx, 'kategori')).map((k, v) => MapEntry(v, k));

      // Baris yang dirujuk tapi belum datang dibuat sementara; isinya ditimpa saat barisnya tiba.
      Future<int?> rujuk(String tabel, Map<String, int> peta, Object? uid, String jenis) async {
        if (uid is! String || uid.isEmpty) return null;
        final ada = peta[uid];
        if (ada != null) return ada;
        final id = await tx.insert(
            tabel,
            tabel == 'dompet'
                ? {'nama': '…', 'saldo_awal': 0, 'arsip': 0, 'uid': uid, 'kotor': 0}
                : {
                    'nama': '…',
                    'emoji': '🏷️',
                    'jenis': jenis,
                    'kelompok': Kelompok.operasional,
                    'arsip': 0,
                    'uid': uid,
                    'kotor': 0
                  });
        peta[uid] = id;
        return id;
      }

      for (final b in baris) {
        final tabel = b['tabel'] as String;
        if (!tabelSinkron.contains(tabel)) continue;
        final uid = b['uid'] as String;
        final peta = tabel == 'dompet' ? uidDompet : (tabel == 'kategori' ? uidKategori : null);
        final lokal = await tx.query(tabel, columns: ['id', 'kotor'], where: 'uid = ?', whereArgs: [uid]);
        final id = lokal.isEmpty ? null : lokal.first['id'] as int;
        if (id != null && lokal.first['kotor'] != 0) continue; // perubahan di HP ini belum terkirim

        if (b['hapus'] == 1) {
          if (id == null) continue;
          if (tabel == 'transaksi') {
            await tx.delete(tabel, where: 'id = ?', whereArgs: [id]);
            continue;
          }
          // Dompet / kategori yang masih dipakai transaksi di HP ini: arsipkan saja (dan kabari HP lain).
          final kolom = tabel == 'dompet' ? 'dompet_id = ? OR dompet_tujuan_id = ?' : 'kategori_id = ? OR -1 = ?';
          final n = Sqflite.firstIntValue(await tx.rawQuery('SELECT COUNT(*) FROM transaksi WHERE $kolom', [id, id]));
          if ((n ?? 0) > 0) {
            await tx.update(tabel, {'arsip': 1, 'kotor': _kini}, where: 'id = ?', whereArgs: [id]);
          } else {
            await tx.delete(tabel, where: 'id = ?', whereArgs: [id]);
            peta?.remove(uid);
          }
          continue;
        }

        final i = Map<String, dynamic>.from(b['isi'] as Map? ?? const {});
        final Map<String, Object?> m;
        if (tabel == 'dompet') {
          m = {'nama': '${i['nama'] ?? ''}', 'saldo_awal': (i['saldo_awal'] as num?)?.toInt() ?? 0, 'arsip': i['arsip'] == 1 ? 1 : 0};
        } else if (tabel == 'kategori') {
          m = {
            'nama': '${i['nama'] ?? ''}',
            'emoji': '${i['emoji'] ?? '🏷️'}',
            'jenis': i['jenis'] == Jenis.masuk ? Jenis.masuk : Jenis.keluar,
            'kelompok': '${i['kelompok'] ?? Kelompok.operasional}',
            'arsip': i['arsip'] == 1 ? 1 : 0,
          };
        } else {
          final jenis = '${i['jenis'] ?? Jenis.keluar}';
          final dompetId = await rujuk('dompet', uidDompet, i['dompet'], jenis);
          if (dompetId == null || DateTime.tryParse('${i['tanggal']}') == null) continue;
          m = {
            'tanggal': '${i['tanggal']}',
            'jenis': jenis,
            'jumlah': (i['jumlah'] as num?)?.toInt() ?? 0,
            'kategori_id': await rujuk('kategori', uidKategori, i['kategori'], jenis),
            'dompet_id': dompetId,
            'dompet_tujuan_id': await rujuk('dompet', uidDompet, i['dompet_tujuan'], jenis),
            'catatan': '${i['catatan'] ?? ''}',
          };
        }
        if (id == null) {
          final baru = await tx.insert(tabel, {...m, 'uid': uid, 'kotor': 0});
          peta?[uid] = baru;
        } else {
          await tx.update(tabel, {...m, 'kotor': 0}, where: 'id = ?', whereArgs: [id]);
        }
      }
    });
    await _selesai();
  }

  /// Pemilik baru mengaktifkan sinkron: semua data di HP ini dikirim.
  static Future<void> tandaiSemuaKotor() async {
    await _db.transaction((tx) async {
      for (final t in tabelSinkron) {
        await tx.update(t, {'kotor': _kini});
      }
      await tx.delete('terhapus');
    });
  }

  /// Kosongkan lalu isi dompet & kategori bawaan (mis. kasir keluar dari usaha).
  static Future<void> mulaiBaru() async {
    await kosongkan();
    await _isiAwal(_db);
    await _selesai();
  }

  /// HP bergabung ke usaha yang sudah ada: data di HP ini diganti data usaha.
  static Future<void> kosongkan() async {
    await _db.transaction((tx) async {
      for (final t in [...tabelSinkron.reversed, 'terhapus']) {
        await tx.delete(t);
      }
    });
    await _selesai();
  }
}
