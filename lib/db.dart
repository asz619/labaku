import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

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

class Db {
  static late Database _db;

  /// Naik setiap ada perubahan data, agar layar menyegarkan diri.
  static final berubah = ValueNotifier<int>(0);
  static void _ubah() => berubah.value++;

  /// Salinan di memori agar daftar transaksi bisa menampilkan nama kategori / dompet.
  static Map<int, Kategori> kategori = {};
  static Map<int, Dompet> dompet = {};

  static Future<void> init() async {
    _db = await openDatabase(
      p.join(await getDatabasesPath(), 'labaku.db'),
      version: 1,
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
        await _isiAwal(db);
      },
    );
    await muatUlang();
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
    await db.insert('dompet', Dompet(nama: 'Kas / Tunai').keMap());
    for (final k in kategoriBawaan) {
      await db.insert('kategori', Kategori(nama: k.$1, emoji: k.$2, jenis: k.$3, kelompok: k.$4).keMap());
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
    if (d.id == null) {
      await _db.insert('dompet', d.keMap());
    } else {
      await _db.update('dompet', d.keMap(), where: 'id = ?', whereArgs: [d.id]);
    }
    await _selesai();
  }

  /// Hapus bila belum dipakai; bila sudah ada transaksi, dompet diarsipkan (riwayat tetap utuh).
  static Future<bool> hapusDompet(Dompet d) async {
    final n = Sqflite.firstIntValue(await _db.rawQuery(
            'SELECT COUNT(*) FROM transaksi WHERE dompet_id = ? OR dompet_tujuan_id = ?', [d.id, d.id])) ??
        0;
    if (n == 0) {
      await _db.delete('dompet', where: 'id = ?', whereArgs: [d.id]);
    } else {
      await _db.update('dompet', {'arsip': 1}, where: 'id = ?', whereArgs: [d.id]);
    }
    await _selesai();
    return n == 0;
  }

  // ---------------- Kategori ----------------

  static List<Kategori> kategoriJenis(String jenis) =>
      kategori.values.where((k) => k.jenis == jenis && !k.arsip).toList();

  static Future<void> simpanKategori(Kategori k) async {
    if (k.id == null) {
      await _db.insert('kategori', k.keMap());
    } else {
      await _db.update('kategori', k.keMap(), where: 'id = ?', whereArgs: [k.id]);
    }
    await _selesai();
  }

  static Future<bool> hapusKategori(Kategori k) async {
    final n = Sqflite.firstIntValue(
            await _db.rawQuery('SELECT COUNT(*) FROM transaksi WHERE kategori_id = ?', [k.id])) ??
        0;
    if (n == 0) {
      await _db.delete('kategori', where: 'id = ?', whereArgs: [k.id]);
    } else {
      await _db.update('kategori', {'arsip': 1}, where: 'id = ?', whereArgs: [k.id]);
    }
    await _selesai();
    return n == 0;
  }

  // ---------------- Transaksi ----------------

  static Future<void> simpanTransaksi(Transaksi t) async {
    if (t.id == null) {
      await _db.insert('transaksi', t.keMap());
    } else {
      await _db.update('transaksi', t.keMap(), where: 'id = ?', whereArgs: [t.id]);
    }
    await _selesai();
  }

  static Future<void> hapusTransaksi(int id) async {
    await _db.delete('transaksi', where: 'id = ?', whereArgs: [id]);
    await _selesai();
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
    await _db.transaction((tx) async {
      await tx.delete('transaksi');
      await tx.delete('kategori');
      await tx.delete('dompet');
      for (final r in d) {
        await tx.insert('dompet', r);
      }
      for (final r in k) {
        await tx.insert('kategori', r);
      }
      for (final r in t) {
        await tx.insert('transaksi', r);
      }
    });
    await _selesai();
  }
}
