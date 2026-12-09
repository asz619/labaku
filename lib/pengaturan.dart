import 'package:shared_preferences/shared_preferences.dart';

const jenisUsahaPilihan = [
  'Warung / toko kelontong',
  'Makanan & minuman',
  'Kue & camilan',
  'Pakaian & fesyen',
  'Jualan online',
  'Jasa (servis, laundry, salon, dll)',
  'Pertanian & peternakan',
  'Kerajinan & produksi',
  'Agen pulsa / PPOB',
  'Lainnya',
];

const provinsiPilihan = [
  'Aceh', 'Sumatera Utara', 'Sumatera Barat', 'Riau', 'Kepulauan Riau', 'Jambi', 'Sumatera Selatan',
  'Kepulauan Bangka Belitung', 'Bengkulu', 'Lampung', 'DKI Jakarta', 'Jawa Barat', 'Banten', 'Jawa Tengah',
  'DI Yogyakarta', 'Jawa Timur', 'Bali', 'Nusa Tenggara Barat', 'Nusa Tenggara Timur', 'Kalimantan Barat',
  'Kalimantan Tengah', 'Kalimantan Selatan', 'Kalimantan Timur', 'Kalimantan Utara', 'Sulawesi Utara',
  'Gorontalo', 'Sulawesi Tengah', 'Sulawesi Barat', 'Sulawesi Selatan', 'Sulawesi Tenggara', 'Maluku',
  'Maluku Utara', 'Papua', 'Papua Barat', 'Papua Barat Daya', 'Papua Selatan', 'Papua Tengah', 'Papua Pegunungan',
];

/// Pengaturan disimpan di perangkat (SharedPreferences) dan dimuat sekali saat mulai.
class Pengaturan {
  static late SharedPreferences _sp;

  static Future<void> muat() async => _sp = await SharedPreferences.getInstance();

  static String get usaha => _sp.getString('usaha') ?? '';
  static set usaha(String v) => _sp.setString('usaha', v.trim());

  static bool get sudahMulai => _sp.getBool('sudah_mulai') ?? false;
  static set sudahMulai(bool v) => _sp.setBool('sudah_mulai', v);

  static String get pin => _sp.getString('pin') ?? '';
  static set pin(String v) => _sp.setString('pin', v);

  /// Pengingat harian "sudah catat hari ini?"
  static bool get pengingat => _sp.getBool('pengingat') ?? false;
  static set pengingat(bool v) => _sp.setBool('pengingat', v);

  static int get jamPengingat => _sp.getInt('jam_pengingat') ?? 20;
  static set jamPengingat(int v) => _sp.setInt('jam_pengingat', v);

  /// Sembunyikan angka saldo di beranda (privasi saat HP dipegang orang lain).
  static bool get sembunyiSaldo => _sp.getBool('sembunyi_saldo') ?? false;
  static set sembunyiSaldo(bool v) => _sp.setBool('sembunyi_saldo', v);

  static DateTime? get backupTerakhir {
    final ms = _sp.getInt('backup_terakhir');
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  static void tandaiBackup() => _sp.setInt('backup_terakhir', DateTime.now().millisecondsSinceEpoch);

  static int get proSampai => _sp.getInt('pro_sampai') ?? 0;
  static set proSampai(int v) => _sp.setInt('pro_sampai', v);

  /// Masa coba Pro gratis (sekali per pemasangan).
  static int get cobaSampai => _sp.getInt('coba_sampai') ?? 0;
  static set cobaSampai(int v) => _sp.setInt('coba_sampai', v);

  // ---------- Kutipan harian ----------
  static String get kutipanTanggal => _sp.getString('kutipan_tanggal') ?? '';
  static set kutipanTanggal(String v) => _sp.setString('kutipan_tanggal', v);
  static String get kutipanTeks => _sp.getString('kutipan_teks') ?? '';
  static set kutipanTeks(String v) => _sp.setString('kutipan_teks', v);
  static String get kutipanSumber => _sp.getString('kutipan_sumber') ?? '';
  static set kutipanSumber(String v) => _sp.setString('kutipan_sumber', v);
  /// Daftar kutipan dari web (JSON) & tanggal terakhir diambil.
  static String get kutipanWeb => _sp.getString('kutipan_web') ?? '[]';
  static set kutipanWeb(String v) => _sp.setString('kutipan_web', v);
  static String get kutipanDiambil => _sp.getString('kutipan_diambil') ?? '';
  static set kutipanDiambil(String v) => _sp.setString('kutipan_diambil', v);
  static bool get tampilKutipan => _sp.getBool('tampil_kutipan') ?? true;
  static set tampilKutipan(bool v) => _sp.setBool('tampil_kutipan', v);

  // ---------- Daftar usaha di gembalausaha.online (opsional, atas izin) ----------
  static bool get daftarUsaha => _sp.getBool('daftar_usaha') ?? false;
  static set daftarUsaha(bool v) => _sp.setBool('daftar_usaha', v);
  static String get jenisUsaha => _sp.getString('jenis_usaha') ?? '';
  static set jenisUsaha(String v) => _sp.setString('jenis_usaha', v.trim());
  static String get kota => _sp.getString('kota') ?? '';
  static set kota(String v) => _sp.setString('kota', v.trim());
  static String get provinsi => _sp.getString('provinsi') ?? '';
  static set provinsi(String v) => _sp.setString('provinsi', v);
  static String get deskripsiUsaha => _sp.getString('deskripsi_usaha') ?? '';
  static set deskripsiUsaha(String v) => _sp.setString('deskripsi_usaha', v.trim());
  static String get waUsaha => _sp.getString('wa_usaha') ?? '';
  static set waUsaha(String v) => _sp.setString('wa_usaha', v.trim());
  /// Izin kartu usaha dilihat pengguna lain di Info Usaha.
  static bool get tampilInfo => _sp.getBool('tampil_info') ?? false;
  static set tampilInfo(bool v) => _sp.setBool('tampil_info', v);
  /// Izin nomor WA ikut tampil di kartu.
  static bool get tampilWa => _sp.getBool('tampil_wa') ?? false;
  static set tampilWa(bool v) => _sp.setBool('tampil_wa', v);
  /// Izin kirim ringkasan laba bulanan ke admin LabaKu (tidak pernah tampil ke pengguna lain).
  static bool get kirimLaba => _sp.getBool('kirim_laba') ?? false;
  static set kirimLaba(bool v) => _sp.setBool('kirim_laba', v);
  static String get idPemasangan => _sp.getString('id_pemasangan') ?? '';
  static set idPemasangan(String v) => _sp.setString('id_pemasangan', v);
  static String get usahaTerkirim => _sp.getString('usaha_terkirim') ?? '';
  static set usahaTerkirim(String v) => _sp.setString('usaha_terkirim', v);
  static bool get hapusTertunda => _sp.getBool('hapus_tertunda') ?? false;
  static set hapusTertunda(bool v) => _sp.setBool('hapus_tertunda', v);

  // ---------- Sinkron banyak HP (gembalausaha.online) ----------
  static String get sinkronToken => _sp.getString('sinkron_token') ?? '';
  static set sinkronToken(String v) => _sp.setString('sinkron_token', v);
  /// pemilik / kasir
  static String get sinkronPeran => _sp.getString('sinkron_peran') ?? '';
  static set sinkronPeran(String v) => _sp.setString('sinkron_peran', v);
  /// Versi terakhir dari server yang sudah diterapkan di HP ini.
  static int get sinkronVersi => _sp.getInt('sinkron_versi') ?? 0;
  static set sinkronVersi(int v) => _sp.setInt('sinkron_versi', v);
  static int get sinkronTerakhir => _sp.getInt('sinkron_terakhir') ?? 0;
  static set sinkronTerakhir(int v) => _sp.setInt('sinkron_terakhir', v);
  static String get kodePulih => _sp.getString('kode_pulih') ?? '';
  static set kodePulih(String v) => _sp.setString('kode_pulih', v);
  static String get namaPerangkat => _sp.getString('nama_perangkat') ?? '';
  static set namaPerangkat(String v) => _sp.setString('nama_perangkat', v.trim());
  /// Pro milik usaha (dari langganan pemilik), berlaku untuk semua HP anggota.
  static int get timProSampai => _sp.getInt('tim_pro_sampai') ?? 0;
  static set timProSampai(int v) => _sp.setInt('tim_pro_sampai', v);

  static Map<String, dynamic> ekspor() => {
        'usaha': usaha,
        'jenis_usaha': jenisUsaha,
        'provinsi': provinsi,
        'kota': kota,
        'deskripsi_usaha': deskripsiUsaha,
        'wa_usaha': waUsaha,
      };

  static void impor(Map<String, dynamic> m) {
    if (m['usaha'] is String) usaha = m['usaha'];
    if (m['jenis_usaha'] is String) jenisUsaha = m['jenis_usaha'];
    if (m['provinsi'] is String) provinsi = m['provinsi'];
    if (m['kota'] is String) kota = m['kota'];
    if (m['deskripsi_usaha'] is String) deskripsiUsaha = m['deskripsi_usaha'];
    if (m['wa_usaha'] is String) waUsaha = m['wa_usaha'];
  }
}
