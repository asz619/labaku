import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'db.dart';
import 'pengaturan.dart';
import 'pro.dart';
import 'web.dart';

class GalatSinkron implements Exception {
  final String pesan;
  final String kode;
  const GalatSinkron(this.pesan, [this.kode = '']);
  @override
  String toString() => pesan;
}

/// Satu usaha di beberapa HP lewat gembalausaha.online.
///
/// Semua HP tetap mencatat secara offline. Saat ada internet: kirim perubahan dari HP ini (dorong),
/// lalu ambil perubahan dari HP lain (tarik). Bila dua HP mengubah transaksi yang sama,
/// yang terakhir sampai di server yang dipakai.
class Sinkron {
  static const _url = '${Web.alamat}/sinkron.php';
  static const _waktu = Duration(seconds: 25);

  /// Pesan status untuk layar ('' = baik-baik saja).
  static final status = ValueNotifier<String>('');

  /// Naik saat peran / keanggotaan berubah, agar layar menyesuaikan.
  static final peranBerubah = ValueNotifier<int>(0);

  static bool get aktif => Pengaturan.sinkronToken.isNotEmpty;
  static bool get pemilik => aktif && Pengaturan.sinkronPeran == 'pemilik';
  static bool get kasir => aktif && Pengaturan.sinkronPeran == 'kasir';

  static Timer? _tunda;
  static Timer? _berkala;
  static bool _sedang = false;
  static bool _ulang = false;

  static void init() {
    Db.setelahUbahLokal = () {
      if (!aktif) return;
      _tunda?.cancel();
      _tunda = Timer(const Duration(seconds: 3), jalankan);
    };
    _berkala ??= Timer.periodic(const Duration(minutes: 2), (_) => jalankan());
  }

  static Future<Map<String, dynamic>> _kirim(Map<String, Object?> isi) async {
    http.Response? r;
    try {
      r = await http
          .post(Uri.parse(_url),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                ...isi,
                'token': Pengaturan.sinkronToken,
                'pro': Pro.i.milikSendiri,
              }))
          .timeout(_waktu);
    } catch (_) {
      r = null;
    }
    if (r == null) throw const GalatSinkron('Belum tersambung internet — dicoba lagi otomatis.', 'offline');
    Map<String, dynamic> m;
    try {
      m = Map<String, dynamic>.from(jsonDecode(utf8.decode(r.bodyBytes)) as Map);
    } catch (_) {
      throw GalatSinkron('Server belum siap (kode ${r.statusCode}).', 'server');
    }
    if (r.statusCode != 200) {
      throw GalatSinkron('${m['galat'] ?? 'Gagal (kode ${r.statusCode})'}', '${m['kode'] ?? ''}');
    }
    return m;
  }

  static void _simpanInfo(Map<String, dynamic> m) {
    if (m['peran'] is String && m['peran'] != Pengaturan.sinkronPeran) {
      Pengaturan.sinkronPeran = m['peran'];
      peranBerubah.value++;
    }
    if (m['nama_usaha'] is String && (m['nama_usaha'] as String).isNotEmpty) {
      Pengaturan.usaha = m['nama_usaha'];
    }
    if (m['pro_sampai'] is num) {
      Pengaturan.timProSampai = (m['pro_sampai'] as num).toInt();
      Pro.i.segarkan();
    }
  }

  /// Kirim lalu ambil perubahan. Aman dipanggil kapan saja (tidak berjalan ganda).
  static Future<bool> jalankan() async {
    if (!aktif) return false;
    if (_sedang) {
      _ulang = true;
      return false;
    }
    _sedang = true;
    var berhasil = false;
    try {
      // ---- Dorong ----
      for (var putaran = 0; putaran < 50; putaran++) {
        final baris = await Db.barisKotor(hanyaTransaksi: kasir);
        if (baris.isEmpty) break;
        final r = await _kirim({
          'aksi': 'dorong',
          'baris': [
            for (final b in baris) {'tabel': b['tabel'], 'uid': b['uid'], 'isi': b['isi'], 'hapus': b['hapus']}
          ],
        });
        _simpanInfo(r);
        await Db.tandaiTerkirim(baris, kasir: kasir);
        if (baris.length < 500) break;
      }
      // ---- Tarik ----
      for (var putaran = 0; putaran < 500; putaran++) {
        final r = await _kirim({'aksi': 'tarik', 'sejak': Pengaturan.sinkronVersi});
        _simpanInfo(r);
        final baris = [for (final e in (r['baris'] as List? ?? const [])) Map<String, dynamic>.from(e as Map)];
        await Db.terapkan(baris);
        if (baris.isNotEmpty) Pengaturan.sinkronVersi = (baris.last['versi'] as num).toInt();
        if (r['lagi'] != true) break;
      }
      Pengaturan.sinkronTerakhir = DateTime.now().millisecondsSinceEpoch;
      status.value = '';
      berhasil = true;
    } on GalatSinkron catch (e) {
      if (e.kode == 'dicabut') {
        await _lepas(hapusData: kasir);
        status.value = 'HP ini sudah dikeluarkan dari usaha oleh pemilik.';
      } else {
        status.value = e.pesan;
      }
    } catch (e) {
      status.value = 'Sinkron gagal: $e';
    } finally {
      _sedang = false;
      if (_ulang) {
        _ulang = false;
        Timer(const Duration(seconds: 1), jalankan);
      }
    }
    return berhasil;
  }

  static Future<void> _pakai(Map<String, dynamic> r) async {
    Pengaturan.sinkronToken = r['token'] as String;
    Pengaturan.sinkronPeran = r['peran'] as String;
    Pengaturan.sinkronVersi = 0;
    // Usaha bersama: daftar usaha opsional di web tidak perlu, dan nama usaha mengikuti server.
    _simpanInfo(r);
    peranBerubah.value++;
  }

  /// Pemilik membuat usaha bersama dari data di HP ini. Mengembalikan kode pemulihan.
  static Future<String> buatUsaha() async {
    final r = await _kirim({
      'aksi': 'buat',
      'nama_usaha': Pengaturan.usaha.isEmpty ? 'Usaha saya' : Pengaturan.usaha,
      'nama_perangkat': Pengaturan.namaPerangkat,
    });
    await Db.tandaiSemuaKotor();
    await _pakai(r);
    Pengaturan.kodePulih = '${r['kode_pulih']}';
    await jalankan();
    return Pengaturan.kodePulih;
  }

  /// HP ini bergabung dengan kode undangan / kode pemulihan. Data di HP ini diganti data usaha.
  static Future<bool> gabung(String kode, {bool pemulihan = false}) async {
    final r = await _kirim(pemulihan
        ? {'aksi': 'pulih', 'kode_pulih': kode, 'nama_perangkat': Pengaturan.namaPerangkat}
        : {'aksi': 'gabung', 'kode': kode, 'nama_perangkat': Pengaturan.namaPerangkat});
    await Db.kosongkan();
    await _pakai(r);
    if (pemulihan) Pengaturan.kodePulih = kode.toUpperCase();
    return jalankan();
  }

  static Future<String> undang(String peran) async => '${(await _kirim({'aksi': 'undang', 'peran': peran}))['kode']}';

  static Future<List<Map<String, dynamic>>> daftarPerangkat() async {
    final r = await _kirim({'aksi': 'perangkat'});
    _simpanInfo(r);
    return [for (final e in r['perangkat'] as List) Map<String, dynamic>.from(e as Map)];
  }

  static Future<void> cabut(int id) => _kirim({'aksi': 'cabut', 'id': id});

  static Future<void> gantiNamaUsaha() async {
    if (!pemilik) return;
    try {
      await _kirim({'aksi': 'ganti_nama', 'nama_usaha': Pengaturan.usaha});
    } catch (_) {}
  }

  /// Keluar dari usaha bersama. Kasir: data usaha dihapus dari HP ini.
  static Future<void> keluar({required bool hapusData}) async {
    await jalankan(); // kirim catatan terakhir dulu
    try {
      await _kirim({'aksi': 'keluar'});
    } catch (_) {}
    await _lepas(hapusData: hapusData);
  }

  /// Pemilik: hapus usaha bersama & semua datanya dari server. Data di HP ini tetap ada.
  static Future<void> hapusDariServer() async {
    await _kirim({'aksi': 'hapus_usaha'});
    await _lepas(hapusData: false);
  }

  static Future<void> _lepas({required bool hapusData}) async {
    Pengaturan.sinkronToken = '';
    Pengaturan.sinkronPeran = '';
    Pengaturan.sinkronVersi = 0;
    Pengaturan.timProSampai = 0;
    Pengaturan.kodePulih = '';
    if (hapusData) await Db.mulaiBaru();
    Pro.i.segarkan();
    peranBerubah.value++;
  }
}
