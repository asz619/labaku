import 'dart:math';

import 'package:flutter/material.dart';

import '../cadangan.dart';
import '../db.dart';
import '../format.dart';
import '../laporan_pdf.dart';
import '../pro.dart';
import '../tema.dart';
import 'pro_layar.dart';
import 'umum.dart';

class Laporan extends StatefulWidget {
  const Laporan({super.key});

  @override
  State<Laporan> createState() => _LaporanState();
}

class _LaporanState extends State<Laporan> {
  DateTime _bulan = DateTime(DateTime.now().year, DateTime.now().month);
  bool _tahunan = false;
  bool _arus = false; // false = laba rugi, true = arus kas

  @override
  void initState() {
    super.initState();
    Pro.i.addListener(_segarkan);
  }

  @override
  void dispose() {
    Pro.i.removeListener(_segarkan);
    super.dispose();
  }

  void _segarkan() {
    if (mounted) setState(() {});
  }

  DateTime get _dari => _tahunan ? DateTime(_bulan.year) : _bulan;
  DateTime get _sampai => _tahunan ? DateTime(_bulan.year + 1) : DateTime(_bulan.year, _bulan.month + 1);
  String get _periode => _tahunan ? 'Tahun ${_bulan.year}' : namaBulan(_bulan);

  Future<bool> _butuhPro(String alasan) async {
    if (Pro.i.aktif) return true;
    await ProLayar.tawarkan(context, alasan: alasan);
    return Pro.i.aktif;
  }

  Future<void> _pdf(LabaRugi lr) async {
    if (!await _butuhPro('Laporan PDF siap kirim ke bank, koperasi, atau mitra adalah fitur LabaKu Pro.')) return;
    final rinci = _tahunan ? await Db.perBulan(DateTime(_bulan.year, 12), 12) : null;
    await bagikanPdfLabaRugi(lr, _periode, perBulan: rinci);
  }

  Future<void> _pdfArus() async {
    if (!await _butuhPro('Laporan arus kas adalah fitur LabaKu Pro.')) return;
    await bagikanPdfArusKas(await Db.arusKas(_dari, _sampai), _periode);
  }

  Future<void> _csv() async {
    if (!await _butuhPro('Ekspor ke Excel adalah fitur LabaKu Pro.')) return;
    await Cadangan.eksporCsv(_dari, _sampai, _periode);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.ios_share),
            tooltip: 'Bagikan laporan',
            onSelected: (v) async {
              if (v == 'pdf') {
                await _pdf(await Db.labaRugi(_dari, _sampai));
              } else if (v == 'arus') {
                await _pdfArus();
              } else {
                await _csv();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                  value: 'pdf',
                  child: Text('Laporan laba rugi (PDF)${Pro.i.aktif ? '' : ' • Pro'}')),
              PopupMenuItem(
                  value: 'arus',
                  child: Text('Laporan arus kas (PDF)${Pro.i.aktif ? '' : ' • Pro'}')),
              PopupMenuItem(
                  value: 'csv',
                  child: Text('Daftar transaksi (Excel/CSV)${Pro.i.aktif ? '' : ' • Pro'}')),
            ],
          ),
        ],
      ),
      body: DengarData(builder: (c) => _isi()),
    );
  }

  Widget _isi() {
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: SegmentedButton<bool>(
            segments: [
              const ButtonSegment(value: false, label: Text('Laba rugi'), icon: Icon(Icons.trending_up)),
              ButtonSegment(
                  value: true,
                  label: Text(Pro.i.aktif ? 'Arus kas' : 'Arus kas 🔒'),
                  icon: const Icon(Icons.account_balance_wallet_outlined)),
            ],
            selected: {_arus},
            onSelectionChanged: (s) async {
              if (s.first && !await _butuhPro('Laporan arus kas (saldo awal, uang masuk-keluar, saldo akhir '
                  'per dompet) adalah fitur LabaKu Pro.')) {
                return;
              }
              setState(() => _arus = s.first);
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: SegmentedButton<bool>(
            segments: [
              const ButtonSegment(value: false, label: Text('Bulanan')),
              ButtonSegment(value: true, label: Text(Pro.i.aktif ? 'Tahunan' : 'Tahunan 🔒')),
            ],
            selected: {_tahunan},
            onSelectionChanged: (s) async {
              if (s.first && !await _butuhPro('Laporan tahunan & grafik 12 bulan adalah fitur LabaKu Pro.')) {
                return;
              }
              setState(() => _tahunan = s.first);
            },
          ),
        ),
        PemilihBulan(
          bulan: _tahunan ? DateTime(_bulan.year, 1) : _bulan,
          langkah: _tahunan ? 12 : 1,
          label: _tahunan ? (b) => 'Tahun ${b.year}' : null,
          ubah: (b) => setState(() => _bulan = _tahunan ? DateTime(b.year, _bulan.month) : b),
        ),
        if (_arus && Pro.i.aktif)
          _isiArusKas()
        else ...[
        FutureBuilder(
          future: Future.wait([
            Db.labaRugi(_dari, _sampai),
            _tahunan
                ? Db.labaRugi(DateTime(_bulan.year - 1), DateTime(_bulan.year))
                : Db.labaRugi(DateTime(_bulan.year, _bulan.month - 1), _bulan),
          ]),
          builder: (c, s) {
            if (!s.hasData) return const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()));
            final lr = s.data![0];
            final lalu = s.data![1];
            return Column(children: [
              _kartuLaba(lr, lalu),
              _bagian('Pendapatan usaha', Kelompok.pendapatan, lr, lr.pendapatan, warnaMasuk),
              _bagian('Modal barang / bahan (HPP)', Kelompok.hpp, lr, lr.hpp, warnaKeluar),
              _bagian('Biaya operasional', Kelompok.operasional, lr, lr.operasional, warnaKeluar),
              _bagian('Di luar laba rugi', Kelompok.nonLaba, lr, null, warnaPindah,
                  ket: 'Modal, pinjaman & uang yang diambil untuk pribadi. Mengubah saldo, bukan laba.'),
            ]);
          },
        ),
        _grafik(),
        ],
      ],
    );
  }

  // ---------------- Arus kas ----------------

  Widget _isiArusKas() => FutureBuilder<ArusKas>(
        future: Db.arusKas(_dari, _sampai),
        builder: (c, s) {
          if (!s.hasData) {
            return const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()));
          }
          final ak = s.data!;
          final naik = ak.perubahan >= 0;
          final nonLaba = ak.lr.kelompok(Kelompok.nonLaba);
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Card(
              margin: const EdgeInsets.all(16),
              color: naik ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Saldo akhir periode', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(rupiah(ak.akhir),
                        style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: warnaUtama)),
                  ),
                  Text('${naik ? '▲ Kas bertambah' : '▼ Kas berkurang'} ${rupiah(ak.perubahan.abs())}',
                      style: TextStyle(fontSize: 13, color: naik ? warnaLaba : warnaKeluar)),
                  const Divider(height: 24),
                  _baris('Saldo awal', ak.awal, tebal: true),
                  _baris('+ Penerimaan usaha', ak.penerimaanUsaha),
                  _baris('− Pembayaran usaha (modal barang & biaya)', ak.pembayaranUsaha),
                  _baris('= Arus kas dari usaha', ak.arusUsaha, tebal: true),
                  _baris('± Modal, pinjaman & pribadi', ak.arusNonLaba),
                  _baris('= Saldo akhir', ak.akhir, tebal: true),
                ]),
              ),
            ),
            if (ak.arusUsaha < 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  '⚠️ Uang yang keluar untuk usaha lebih besar dari yang masuk. '
                  'Cek stok yang menumpuk, piutang, atau biaya yang bisa ditekan.',
                  style: TextStyle(fontSize: 13, color: Colors.orange.shade900),
                ),
              ),
            if (nonLaba.isNotEmpty) ...[
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Text('Modal, pinjaman & pribadi', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              for (final b in nonLaba)
                ListTile(
                  dense: true,
                  leading: Text(b.kategori.emoji, style: const TextStyle(fontSize: 18)),
                  title: Text('${b.kategori.nama} (${b.jumlahTransaksi}×)'),
                  trailing: Text('${b.kategori.jenis == Jenis.masuk ? '+' : '−'}${rupiah(b.total)}',
                      style: TextStyle(color: b.kategori.jenis == Jenis.masuk ? warnaMasuk : warnaKeluar)),
                ),
            ],
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Text('Per dompet', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            for (final d in ak.dompet) _kartuDompet(d),
            if (ak.totalPindah > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Text('Pindah dana antar dompet ${rupiah(ak.totalPindah)} — tidak mengubah total kas.',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
              ),
          ]);
        },
      );

  Widget _kartuDompet(BarisDompet d) => Card(
        margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            Row(children: [
              Expanded(
                child: Text('${d.dompet.nama}${d.dompet.arsip ? ' (diarsipkan)' : ''}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
              Text(rupiah(d.akhir), style: const TextStyle(fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 4),
            _baris('Saldo awal', d.awal),
            if (d.masuk != 0) _baris('+ Masuk', d.masuk),
            if (d.keluar != 0) _baris('− Keluar', d.keluar),
            if (d.pindahMasuk != 0) _baris('+ Pindahan dari dompet lain', d.pindahMasuk),
            if (d.pindahKeluar != 0) _baris('− Dipindah ke dompet lain', d.pindahKeluar),
          ]),
        ),
      );

  Widget _kartuLaba(LabaRugi lr, LabaRugi lalu) {
    final untung = lr.labaBersih >= 0;
    final selisih = lr.labaBersih - lalu.labaBersih;
    final adaLalu = lalu.rincian.isNotEmpty;
    return Card(
      margin: const EdgeInsets.all(16),
      color: untung ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(untung ? 'Laba bersih' : 'Rugi bersih', style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(rupiah(lr.labaBersih),
                  style: TextStyle(
                      fontSize: 30, fontWeight: FontWeight.bold, color: untung ? warnaLaba : warnaKeluar)),
            ),
            if (lr.margin != null)
              Text('Margin ${lr.margin!.toStringAsFixed(1).replaceAll('.', ',')}% dari pendapatan',
                  style: const TextStyle(fontSize: 12)),
            if (adaLalu)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '${selisih >= 0 ? '▲' : '▼'} ${rupiah(selisih.abs())} dibanding '
                  '${_tahunan ? 'tahun' : 'bulan'} lalu',
                  style: TextStyle(fontSize: 13, color: selisih >= 0 ? warnaLaba : warnaKeluar),
                ),
              ),
            const Divider(height: 24),
            _baris('Pendapatan', lr.pendapatan),
            _baris('− Modal barang (HPP)', lr.hpp),
            _baris('= Laba kotor', lr.labaKotor, tebal: true),
            _baris('− Biaya operasional', lr.operasional),
            _baris('= Laba bersih', lr.labaBersih, tebal: true),
          ],
        ),
      ),
    );
  }

  Widget _baris(String l, int n, {bool tebal = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          Expanded(child: Text(l, style: TextStyle(fontWeight: tebal ? FontWeight.bold : null))),
          Text(rupiah(n), style: TextStyle(fontWeight: tebal ? FontWeight.bold : null)),
        ]),
      );

  Widget _bagian(String judul, String kelompok, LabaRugi lr, int? total, Color warna, {String? ket}) {
    final daftar = lr.kelompok(kelompok);
    if (daftar.isEmpty) return const SizedBox.shrink();
    final maks = daftar.map((b) => b.total).fold<int>(0, (a, b) => max(a, b));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text(judul, style: const TextStyle(fontWeight: FontWeight.bold))),
            if (total != null) Text(rupiah(total), style: TextStyle(fontWeight: FontWeight.bold, color: warna)),
          ]),
          if (ket != null) Text(ket, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
          const SizedBox(height: 6),
          for (final b in daftar)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Text('${b.kategori.emoji}  '),
                    Expanded(child: Text('${b.kategori.nama} (${b.jumlahTransaksi}×)')),
                    Text(
                        '${b.kategori.jenis == Jenis.masuk ? '+' : '−'}${rupiah(b.total)}',
                        style: TextStyle(color: b.kategori.jenis == Jenis.masuk ? warnaMasuk : warnaKeluar)),
                  ]),
                  const SizedBox(height: 3),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: maks == 0 ? 0 : b.total / maks,
                      minHeight: 6,
                      color: warna,
                      backgroundColor: warna.withValues(alpha: .1),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// Grafik laba bersih 6 bulan (bulanan) atau 12 bulan (tahunan). Pro.
  Widget _grafik() {
    if (!Pro.i.aktif) {
      return Card(
        margin: const EdgeInsets.all(16),
        child: ListTile(
          leading: const Icon(Icons.bar_chart, color: warnaUtama),
          title: const Text('Grafik tren laba per bulan'),
          subtitle: const Text('Lihat bulan mana yang paling untung • LabaKu Pro'),
          trailing: const Icon(Icons.lock_outline),
          onTap: () => ProLayar.tawarkan(context),
        ),
      );
    }
    final akhir = _tahunan ? DateTime(_bulan.year, 12) : _bulan;
    return FutureBuilder(
      future: Db.perBulan(akhir, _tahunan ? 12 : 6),
      builder: (c, s) {
        if (!s.hasData) return const SizedBox(height: 200);
        final data = s.data!;
        final maks = data
            .map((e) => max(e.$2.pendapatan, e.$2.labaBersih.abs()))
            .fold<int>(1, (a, b) => max(a, b));
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Tren per bulan', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Row(children: [
                _legenda(warnaMasuk.withValues(alpha: .35), 'Pendapatan'),
                const SizedBox(width: 16),
                _legenda(warnaLaba, 'Laba bersih'),
              ]),
              const SizedBox(height: 12),
              SizedBox(
                height: 180,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final (b, lr) in data)
                      Expanded(
                        child: Tooltip(
                          message: '${namaBulan(b)}\nPendapatan ${rupiah(lr.pendapatan)}\n'
                              'Laba ${rupiah(lr.labaBersih)}',
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(rupiahPendek(lr.labaBersih),
                                    style: TextStyle(
                                        fontSize: 9, color: lr.labaBersih >= 0 ? warnaLaba : warnaKeluar)),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  _batang(lr.pendapatan / maks * 140, warnaMasuk.withValues(alpha: .35)),
                                  const SizedBox(width: 2),
                                  _batang(lr.labaBersih.abs() / maks * 140,
                                      lr.labaBersih >= 0 ? warnaLaba : warnaKeluar),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(bulanPendek(b), style: const TextStyle(fontSize: 10)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _batang(double tinggi, Color warna) => Container(
        width: _tahunan ? 7 : 14,
        height: max(tinggi, 1),
        decoration: BoxDecoration(color: warna, borderRadius: BorderRadius.circular(2)),
      );

  Widget _legenda(Color w, String l) => Row(children: [
        Container(width: 10, height: 10, color: w),
        const SizedBox(width: 4),
        Text(l, style: const TextStyle(fontSize: 12)),
      ]);
}
