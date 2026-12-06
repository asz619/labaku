import 'package:flutter/material.dart';

import '../cadangan.dart';
import '../db.dart';
import '../format.dart';
import '../pengaturan.dart';
import '../pro.dart';
import '../sinkron.dart';
import '../tema.dart';
import 'dompet_layar.dart';
import 'form_transaksi.dart';
import 'kartu_kutipan.dart';
import 'pengaturan_layar.dart';
import 'pro_layar.dart';
import 'umum.dart';

class Beranda extends StatefulWidget {
  final VoidCallback keRiwayat;
  const Beranda({super.key, required this.keRiwayat});

  @override
  State<Beranda> createState() => _BerandaState();
}

class _BerandaState extends State<Beranda> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(Pengaturan.usaha.isEmpty ? 'LabaKu' : Pengaturan.usaha),
        actions: [
          if (!Sinkron.kasir)
            IconButton(
            tooltip: Pengaturan.sembunyiSaldo ? 'Tampilkan saldo' : 'Sembunyikan saldo',
            icon: Icon(Pengaturan.sembunyiSaldo ? Icons.visibility_off : Icons.visibility),
            onPressed: () => setState(() => Pengaturan.sembunyiSaldo = !Pengaturan.sembunyiSaldo),
          ),
          IconButton(
            tooltip: 'Pengaturan',
            icon: const Icon(Icons.settings),
            onPressed: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const PengaturanLayar()));
              if (mounted) setState(() {});
            },
          ),
        ],
      ),
      body: DengarData(builder: (c) => _isi(c)),
    );
  }

  Widget _isi(BuildContext context) {
    final sekarang = DateTime.now();
    final awal = DateTime(sekarang.year, sekarang.month);
    final hari = hariIni();
    return FutureBuilder(
      future: Future.wait([
        Db.labaRugi(hari, hari.add(const Duration(days: 1))),
        Db.labaRugi(awal, DateTime(awal.year, awal.month + 1)),
        Db.transaksiAntara(DateTime(2000), DateTime(2100), batas: 8),
        Db.jumlahTransaksi(),
      ]),
      builder: (c, s) {
        if (!s.hasData) return const Center(child: CircularProgressIndicator());
        final hariIniLr = s.data![0] as LabaRugi;
        final bulanLr = s.data![1] as LabaRugi;
        final terbaru = s.data![2] as List<Transaksi>;
        final total = s.data![3] as int;
        final kasir = Sinkron.kasir;
        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            if (Sinkron.aktif) _statusSinkron(),
            if (kasir) _kartuKasir() else _kartuSaldo(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor: warnaMasuk, minimumSize: const Size.fromHeight(56)),
                    onPressed: () => FormTransaksi.buka(context, jenis: Jenis.masuk),
                    icon: const Icon(Icons.add),
                    label: const Text('Uang Masuk', style: TextStyle(fontSize: 16)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor: warnaKeluar, minimumSize: const Size.fromHeight(56)),
                    onPressed: () => FormTransaksi.buka(context, jenis: Jenis.keluar),
                    icon: const Icon(Icons.remove),
                    label: const Text('Uang Keluar', style: TextStyle(fontSize: 16)),
                  ),
                ),
              ]),
            ),
            // Usaha bersama sudah tersimpan di server: pengingat cadangan file tidak perlu.
            if (!Sinkron.aktif) _pengingatCadangan(total),
            if (Pengaturan.tampilKutipan) const KartuKutipan(),
            _judul('Hari ini'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                KotakAngka('Masuk', hariIniLr.totalMasuk, warnaMasuk),
                const SizedBox(width: 8),
                KotakAngka('Keluar', hariIniLr.totalKeluar, warnaKeluar),
              ]),
            ),
            if (!kasir) _judul('Bulan ${namaBulan(sekarang)}'),
            if (!kasir)
              Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                KotakAngka('Pendapatan', bulanLr.pendapatan, warnaMasuk),
                const SizedBox(width: 8),
                KotakAngka('Modal + biaya', bulanLr.hpp + bulanLr.operasional, warnaKeluar),
                const SizedBox(width: 8),
                KotakAngka(bulanLr.labaBersih >= 0 ? 'Laba' : 'Rugi', bulanLr.labaBersih,
                    bulanLr.labaBersih >= 0 ? warnaLaba : warnaKeluar),
              ]),
            ),
            _judul('Transaksi terakhir',
                aksi: terbaru.isEmpty ? null : TextButton(onPressed: widget.keRiwayat, child: const Text('Semua'))),
            if (terbaru.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Belum ada catatan.\nKetuk "Uang Masuk" saat ada penjualan, '
                  '"Uang Keluar" saat belanja atau bayar biaya.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              )
            else
              for (final t in terbaru) TransaksiTile(t, tampilTanggal: true),
            if (!Pro.i.aktif && !kasir && total >= 20) _ajakPro(),
          ],
        );
      },
    );
  }

  Widget _judul(String t, {Widget? aksi}) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 8, 8),
        child: Row(children: [
          Expanded(child: Text(t, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15))),
          if (aksi != null) aksi,
        ]),
      );

  /// HP kasir: tanpa saldo & laba.
  Widget _kartuKasir() => Card(
        margin: const EdgeInsets.all(16),
        color: warnaUtama,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            const Icon(Icons.point_of_sale, color: Colors.white, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(Pengaturan.namaPerangkat.isEmpty ? 'Mode kasir' : Pengaturan.namaPerangkat,
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                const Text('Mode kasir — catatan dikirim ke pemilik', style: TextStyle(color: Colors.white70)),
              ]),
            ),
          ]),
        ),
      );

  Widget _statusSinkron() => ValueListenableBuilder(
        valueListenable: Sinkron.status,
        builder: (c, s, _) => s.isEmpty
            ? const SizedBox.shrink()
            : Card(
                margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                color: Colors.orange.shade50,
                child: ListTile(
                  dense: true,
                  leading: const Icon(Icons.cloud_off_outlined, color: Colors.orange),
                  title: Text(s),
                  trailing: IconButton(icon: const Icon(Icons.sync), onPressed: Sinkron.jalankan),
                ),
              ),
      );

  Widget _kartuSaldo() {
    final dompet = Db.dompetAktif;
    return Card(
      margin: const EdgeInsets.all(16),
      color: warnaUtama,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DompetLayar())),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(children: [
                Text('Total saldo usaha', style: TextStyle(color: Colors.white70)),
                Spacer(),
                Text('Kelola dompet ›', style: TextStyle(color: Colors.white70, fontSize: 12)),
              ]),
              const SizedBox(height: 4),
              Text(rpTampil(Db.totalSaldo, rahasia: true),
                  style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
              if (dompet.length > 1) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 16,
                  runSpacing: 4,
                  children: [
                    for (final d in dompet)
                      Text('${d.nama}: ${rpTampil(d.saldo, rahasia: true)}',
                          style: const TextStyle(color: Colors.white, fontSize: 13)),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Keluhan nomor satu di aplikasi sejenis: data hilang. Ingatkan cadangan tiap 7 hari.
  Widget _pengingatCadangan(int total) {
    final terakhir = Pengaturan.backupTerakhir;
    final perlu = total >= 10 && (terakhir == null || DateTime.now().difference(terakhir).inDays >= 7);
    if (!perlu) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      color: Colors.amber.shade50,
      child: ListTile(
        leading: const Icon(Icons.shield_outlined, color: Colors.orange),
        title: Text(terakhir == null ? 'Data belum pernah dicadangkan' : 'Cadangan terakhir ${tgl(terakhir)}'),
        subtitle: const Text('Simpan ke WhatsApp / Google Drive agar aman bila HP hilang atau rusak.'),
        trailing: FilledButton.tonal(
          onPressed: () async {
            await Cadangan.ekspor();
            if (mounted) setState(() {});
          },
          child: const Text('Cadangkan'),
        ),
      ),
    );
  }

  Widget _ajakPro() => Card(
        margin: const EdgeInsets.all(16),
        child: ListTile(
          leading: const Icon(Icons.workspace_premium, color: Colors.amber),
          title: const Text('Laporan tahunan, grafik & PDF'),
          subtitle: Text(Pro.i.bisaCoba ? 'Coba LabaKu Pro gratis ${Pro.hariCoba} hari' : 'Lihat LabaKu Pro'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => ProLayar.tawarkan(context),
        ),
      );
}
