import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'db.dart';
import 'format.dart';
import 'pengaturan.dart';

class Cadangan {
  static String get _stempel => DateFormat('yyyyMMdd-HHmm').format(DateTime.now());

  static Future<File> tulisSementara(String nama, List<int> isi) async {
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/$nama');
    await f.writeAsBytes(isi);
    return f;
  }

  /// Simpan seluruh data ke satu file .json lalu bagikan (ke WA sendiri, Google Drive, email, dsb).
  static Future<void> ekspor() async {
    final data = {
      'app': 'labaku',
      'versi': 1,
      'dibuat': DateTime.now().toIso8601String(),
      'pengaturan': Pengaturan.ekspor(),
      ...await Db.eksporData(),
    };
    final f = await tulisSementara('labaku-cadangan-$_stempel.json', utf8.encode(jsonEncode(data)));
    await Share.shareXFiles([XFile(f.path, mimeType: 'application/json')],
        text: 'Cadangan data LabaKu ${tglJam(DateTime.now())}');
    Pengaturan.tandaiBackup();
  }

  /// Pilih file cadangan. Mengembalikan isi yang valid, atau null bila dibatalkan.
  static Future<Map<String, dynamic>?> pilihFile() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.any, withData: true);
    final bytes = r?.files.single.bytes;
    if (bytes == null) return null;
    final m = jsonDecode(utf8.decode(bytes));
    if (m is! Map<String, dynamic> || m['app'] != 'labaku') {
      throw const FormatException('File ini bukan cadangan LabaKu.');
    }
    return m;
  }

  static Future<void> pulihkan(Map<String, dynamic> m) async {
    await Db.imporData(m);
    if (m['pengaturan'] is Map<String, dynamic>) Pengaturan.impor(m['pengaturan']);
  }

  static String _csv(Object? v) => '"${'${v ?? ''}'.replaceAll('"', '""')}"';

  /// Daftar transaksi dalam rentang, sebagai CSV (dibuka di Excel / Google Sheets).
  static Future<void> eksporCsv(DateTime dari, DateTime sampai, String judul) async {
    final b = StringBuffer('﻿Tanggal;Jenis;Kategori;Kelompok;Dompet;Ke Dompet;Jumlah;Catatan\n');
    final list = (await Db.transaksiAntara(dari, sampai)).reversed;
    for (final t in list) {
      final k = Db.kategori[t.kategoriId];
      b.writeln([
        DateFormat('yyyy-MM-dd HH:mm').format(t.tanggal),
        t.jenis == Jenis.masuk ? 'Masuk' : (t.jenis == Jenis.keluar ? 'Keluar' : 'Pindah'),
        k?.nama ?? '',
        k == null ? '' : Kelompok.label(k.kelompok),
        Db.dompet[t.dompetId]?.nama ?? '',
        Db.dompet[t.dompetTujuanId]?.nama ?? '',
        t.jumlah,
        t.catatan,
      ].map(_csv).join(';'));
    }
    final aman = judul.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    final f = await tulisSementara('labaku-transaksi-$aman.csv', utf8.encode(b.toString()));
    await Share.shareXFiles([XFile(f.path, mimeType: 'text/csv')], text: 'Transaksi LabaKu $judul');
  }
}
