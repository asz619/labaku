import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'pengaturan.dart';

/// Langganan LabaKu Pro lewat Google Play Billing.
///
/// Tanpa server: status Pro disimpan sebagai "berlaku sampai" (+35 hari) dan diperbarui
/// setiap kali aplikasi dibuka (restorePurchases hanya mengembalikan langganan yang masih aktif).
class Pro extends ChangeNotifier {
  Pro._();
  static final Pro i = Pro._();

  /// ID produk langganan di Play Console.
  static const idBulanan = 'labaku_bulanan'; // saran Rp15.000 / bulan
  static const idTahunan = 'labaku_tahunan'; // saran Rp129.000 / tahun
  static const batasDompet = 2; // jumlah dompet pada versi gratis
  static const hariCoba = 7;

  bool aktif = false;
  bool tersedia = false;
  bool memuat = true;
  String? pesan;

  /// Sebab daftar langganan gagal dimuat, untuk ditampilkan di halaman Pro.
  String? alasanGagal;
  bool _sedangMemuat = false;
  List<ProductDetails> produk = [];
  StreamSubscription<List<PurchaseDetails>>? _sub;

  bool get langganan => DateTime.now().millisecondsSinceEpoch < Pengaturan.proSampai;
  bool get masaCoba => DateTime.now().millisecondsSinceEpoch < Pengaturan.cobaSampai;
  bool get bisaCoba => Pengaturan.cobaSampai == 0;
  int get sisaHariCoba => masaCoba
      ? DateTime.fromMillisecondsSinceEpoch(Pengaturan.cobaSampai).difference(DateTime.now()).inHours ~/ 24 + 1
      : 0;

  /// Pro dari usaha bersama: HP kasir / anggota ikut Pro selama pemilik berlangganan.
  bool get dariTim =>
      Pengaturan.sinkronToken.isNotEmpty && DateTime.now().millisecondsSinceEpoch < Pengaturan.timProSampai;

  /// Pro milik HP ini sendiri (langganan / masa coba) — yang boleh memperpanjang Pro tim.
  bool get milikSendiri => langganan || masaCoba;

  void _hitung() => aktif = milikSendiri || dariTim;

  /// Hitung ulang setelah status Pro tim berubah.
  void segarkan() {
    _hitung();
    notifyListeners();
  }

  Future<void> init() async {
    _hitung();
    notifyListeners();
    try {
      final iap = InAppPurchase.instance;
      _sub ??= iap.purchaseStream.listen(_proses, onError: (Object e) {
        pesan = '$e';
        notifyListeners();
      });
    } catch (e) {
      alasanGagal = '$e';
      memuat = false;
      notifyListeners();
      return;
    }
    await muatProduk();
  }

  /// Muat daftar langganan dari Google Play. Bisa dipanggil ulang tanpa menutup aplikasi.
  Future<void> muatProduk() async {
    if (_sedangMemuat) return;
    _sedangMemuat = true;
    memuat = true;
    alasanGagal = null;
    notifyListeners();
    const batas = Duration(seconds: 20);
    try {
      final iap = InAppPurchase.instance;
      tersedia = await iap.isAvailable().timeout(batas);
      if (!tersedia) {
        alasanGagal = 'Google Play tidak bisa dihubungi.';
      } else {
        final r = await iap.queryProductDetails({idBulanan, idTahunan}).timeout(batas);
        final unik = <String, ProductDetails>{};
        for (final d in r.productDetails) {
          unik.putIfAbsent(d.id, () => d);
        }
        produk = unik.values.toList()..sort((a, b) => a.rawPrice.compareTo(b.rawPrice));
        if (produk.isEmpty) {
          alasanGagal = r.error?.message ??
              'Paket langganan belum tersedia di Google Play untuk akun ini (${r.notFoundIDs.join(', ')}).';
        }
        await iap.restorePurchases();
      }
    } on TimeoutException {
      alasanGagal = 'Google Play terlalu lama menjawab.';
    } catch (e) {
      alasanGagal = '$e';
    } finally {
      _sedangMemuat = false;
      memuat = false;
      notifyListeners();
    }
  }

  /// Coba semua fitur Pro gratis beberapa hari, tanpa kartu / pembayaran.
  void mulaiCoba() {
    if (!bisaCoba) return;
    Pengaturan.cobaSampai =
        DateTime.now().add(const Duration(days: hariCoba)).millisecondsSinceEpoch;
    _hitung();
    pesan = 'Masa coba Pro aktif $hariCoba hari. Selamat mencoba!';
    notifyListeners();
  }

  Future<void> _proses(List<PurchaseDetails> list) async {
    for (final p in list) {
      final milikKita = p.productID == idBulanan || p.productID == idTahunan;
      if (milikKita &&
          (p.status == PurchaseStatus.purchased || p.status == PurchaseStatus.restored)) {
        Pengaturan.proSampai =
            DateTime.now().add(const Duration(days: 35)).millisecondsSinceEpoch;
        pesan = null;
      } else if (p.status == PurchaseStatus.error) {
        pesan = p.error?.message ?? 'Pembelian gagal';
      } else if (p.status == PurchaseStatus.pending) {
        pesan = 'Pembayaran sedang diproses…';
      }
      if (p.pendingCompletePurchase) {
        await InAppPurchase.instance.completePurchase(p);
      }
    }
    _hitung();
    notifyListeners();
  }

  Future<void> beli(ProductDetails d) async {
    pesan = null;
    await InAppPurchase.instance.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: d));
  }

  /// Kode akses untuk peninjau Google Play (diisi di Play Console › App access).
  /// Membuka Pro 30 hari di perangkat itu saja. Ganti kode ini bila tersebar.
  static const _kodePeninjau = 'LK-5R8T-1105';

  bool pakaiKode(String kode) {
    if (kode.trim().toUpperCase() != _kodePeninjau) return false;
    Pengaturan.proSampai = DateTime.now().add(const Duration(days: 30)).millisecondsSinceEpoch;
    _hitung();
    pesan = 'Kode diterima. LabaKu Pro aktif 30 hari.';
    notifyListeners();
    return true;
  }

  Future<void> pulihkan() async {
    pesan = 'Memeriksa langganan…';
    notifyListeners();
    await InAppPurchase.instance.restorePurchases();
    await Future<void>.delayed(const Duration(seconds: 3));
    if (!langganan) pesan = 'Belum ada langganan aktif di akun Google ini.';
    notifyListeners();
  }
}
