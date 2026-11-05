import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'format.dart';
import 'kutipan_bawaan.dart';
import 'pengaturan.dart';

/// Sambungan ke gembalausaha.online: kutipan harian & daftar usaha (bila pengguna setuju).
/// Semua bersifat tambahan — gagal tersambung tidak pernah mengganggu pencatatan.
class Web {
  static const alamat = 'https://gembalausaha.online/labaku/api';
  static const _waktu = Duration(seconds: 8);

  // ---------------- Kutipan harian ----------------

  /// Kutipan hari ini (teks, sumber). Berubah sekali sehari, sama sepanjang hari.
  static final kutipan = ValueNotifier<(String, String)>(_hitungKutipan());

  static List<(String, String, String)> _dariWeb() {
    try {
      return (jsonDecode(Pengaturan.kutipanWeb) as List)
          .map((e) => ('${e['teks'] ?? ''}', '${e['sumber'] ?? ''}', '${e['tanggal'] ?? ''}'))
          .where((e) => e.$1.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  static (String, String) _hitungKutipan() {
    final hari = kunciHari(DateTime.now());
    if (Pengaturan.kutipanTanggal == hari && Pengaturan.kutipanTeks.isNotEmpty) {
      return (Pengaturan.kutipanTeks, Pengaturan.kutipanSumber);
    }
    final web = _dariWeb();
    // Kutipan yang dijadwalkan admin untuk tanggal hari ini didahulukan.
    final terjadwal = web.where((e) => e.$3 == hari);
    final (String, String) pilih;
    if (terjadwal.isNotEmpty) {
      pilih = (terjadwal.first.$1, terjadwal.first.$2);
    } else {
      final kumpulan = [
        ...kutipanBawaan,
        for (final e in web.where((e) => e.$3.isEmpty)) (e.$1, e.$2),
      ];
      // Urutan "diacak" tapi tetap: tiap hari maju 7919 langkah (bilangan prima),
      // sehingga tema tidak berurutan dan semua kutipan kebagian sebelum berulang.
      final n = DateTime.now().difference(DateTime(2026)).inDays.abs();
      pilih = kumpulan[(n * 7919) % kumpulan.length];
    }
    Pengaturan.kutipanTanggal = hari;
    Pengaturan.kutipanTeks = pilih.$1;
    Pengaturan.kutipanSumber = pilih.$2;
    return pilih;
  }

  /// Dipanggil saat aplikasi dibuka / kembali aktif.
  static Future<void> segarkan() async {
    kutipan.value = _hitungKutipan();
    await _ambilKutipan();
    if (Pengaturan.daftarUsaha) {
      await kirimUsaha();
    } else if (Pengaturan.hapusTertunda) {
      await hapusUsaha();
    }
  }

  /// Ambil daftar kutipan dari web paling sering sekali sehari.
  static Future<void> _ambilKutipan() async {
    final hari = kunciHari(DateTime.now());
    if (Pengaturan.kutipanDiambil == hari) return;
    try {
      final r = await http.get(Uri.parse('$alamat/kutipan.php')).timeout(_waktu);
      if (r.statusCode != 200) return;
      final m = jsonDecode(utf8.decode(r.bodyBytes));
      if (m is! Map || m['kutipan'] is! List) return;
      Pengaturan.kutipanWeb = jsonEncode(m['kutipan']);
      Pengaturan.kutipanDiambil = hari;
      // Kutipan terjadwal untuk hari ini boleh langsung menggantikan kutipan pagi tadi.
      if (_dariWeb().any((e) => e.$3 == hari)) {
        Pengaturan.kutipanTanggal = '';
        kutipan.value = _hitungKutipan();
      }
    } catch (_) {
      // Tanpa internet: pakai kutipan bawaan.
    }
  }

  // ---------------- Daftar usaha ----------------

  /// Kode acak per pemasangan. Bukan nomor HP, bukan ID perangkat.
  static String get idPemasangan {
    if (Pengaturan.idPemasangan.isEmpty) {
      final r = Random.secure();
      Pengaturan.idPemasangan = List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    }
    return Pengaturan.idPemasangan;
  }

  static String get _isiUsaha => jsonEncode({
        'id': idPemasangan,
        'nama': Pengaturan.usaha,
        'jenis': Pengaturan.jenisUsaha,
        'kota': Pengaturan.kota,
      });

  /// Kirim nama usaha bila pengguna menyalakan "Daftarkan usaha". Hanya dikirim bila isinya berubah.
  static Future<bool> kirimUsaha({bool paksa = false}) async {
    if (!Pengaturan.daftarUsaha || Pengaturan.usaha.isEmpty) return false;
    final isi = _isiUsaha;
    if (!paksa && Pengaturan.usahaTerkirim == isi) return true;
    try {
      final r = await http
          .post(Uri.parse('$alamat/daftar.php'), headers: {'Content-Type': 'application/json'}, body: isi)
          .timeout(_waktu);
      if (r.statusCode == 200) {
        Pengaturan.usahaTerkirim = isi;
        return true;
      }
    } catch (_) {}
    return false;
  }

  /// Hapus data usaha dari server (saat pengguna mematikan pendaftaran).
  static Future<bool> hapusUsaha() async {
    Pengaturan.usahaTerkirim = '';
    if (Pengaturan.idPemasangan.isEmpty) return true;
    try {
      final r = await http
          .post(Uri.parse('$alamat/hapus.php'),
              headers: {'Content-Type': 'application/json'}, body: jsonEncode({'id': idPemasangan}))
          .timeout(_waktu);
      Pengaturan.hapusTertunda = r.statusCode != 200;
    } catch (_) {
      // Tanpa internet: dicoba lagi saat aplikasi dibuka berikutnya.
      Pengaturan.hapusTertunda = true;
    }
    return !Pengaturan.hapusTertunda;
  }
}
