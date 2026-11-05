import 'package:flutter/material.dart';

import '../db.dart';
import '../format.dart';
import '../tema.dart';
import 'form_transaksi.dart';
import 'umum.dart';

class Riwayat extends StatefulWidget {
  const Riwayat({super.key});

  @override
  State<Riwayat> createState() => _RiwayatState();
}

class _RiwayatState extends State<Riwayat> {
  DateTime _bulan = DateTime(DateTime.now().year, DateTime.now().month);
  String? _jenis;
  int? _dompet;
  String _cari = '';
  bool _modeCari = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _modeCari
            ? TextField(
                autofocus: true,
                decoration: const InputDecoration(
                    hintText: 'Cari catatan, kategori, jumlah…', border: InputBorder.none),
                onChanged: (v) => setState(() => _cari = v),
              )
            : const Text('Riwayat'),
        actions: [
          IconButton(
            icon: Icon(_modeCari ? Icons.close : Icons.search),
            onPressed: () => setState(() {
              _modeCari = !_modeCari;
              _cari = '';
            }),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => FormTransaksi.buka(context),
        icon: const Icon(Icons.add),
        label: const Text('Catat'),
      ),
      body: DengarData(builder: (c) => _isi()),
    );
  }

  Widget _isi() {
    final dompet = Db.dompetAktif;
    return Column(
      children: [
        PemilihBulan(bulan: _bulan, ubah: (b) => setState(() => _bulan = b)),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              for (final (v, l) in <(String?, String)>[(null, 'Semua'), (Jenis.masuk, 'Masuk'), (Jenis.keluar, 'Keluar'), (Jenis.pindah, 'Pindah')])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(l),
                    selected: _jenis == v,
                    onSelected: (_) => setState(() => _jenis = v),
                  ),
                ),
              if (dompet.length > 1) ...[
                const SizedBox(width: 8),
                DropdownButton<int?>(
                  value: _dompet,
                  underline: const SizedBox.shrink(),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Semua dompet')),
                    for (final d in dompet) DropdownMenuItem(value: d.id, child: Text(d.nama)),
                  ],
                  onChanged: (v) => setState(() => _dompet = v),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<List<Transaksi>>(
            future: Db.transaksiAntara(_bulan, DateTime(_bulan.year, _bulan.month + 1),
                cari: _cari, jenis: _jenis, dompetId: _dompet),
            builder: (c, s) {
              if (!s.hasData) return const Center(child: CircularProgressIndicator());
              final list = s.data!;
              if (list.isEmpty) {
                return const Center(
                    child: Text('Tidak ada transaksi di bulan ini.', style: TextStyle(color: Colors.grey)));
              }
              final masuk = list.where((t) => t.jenis == Jenis.masuk).fold(0, (a, t) => a + t.jumlah);
              final keluar = list.where((t) => t.jenis == Jenis.keluar).fold(0, (a, t) => a + t.jumlah);

              // Kelompokkan per hari.
              final grup = <String, List<Transaksi>>{};
              for (final t in list) {
                grup.putIfAbsent(kunciHari(t.tanggal), () => []).add(t);
              }
              return ListView(
                padding: const EdgeInsets.only(bottom: 88),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                    child: Row(children: [
                      KotakAngka('Masuk', masuk, warnaMasuk),
                      const SizedBox(width: 8),
                      KotakAngka('Keluar', keluar, warnaKeluar),
                      const SizedBox(width: 8),
                      KotakAngka('Selisih', masuk - keluar, masuk >= keluar ? warnaLaba : warnaKeluar),
                    ]),
                  ),
                  for (final e in grup.entries) ...[
                    Container(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: .5),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      margin: const EdgeInsets.only(top: 8),
                      child: Row(children: [
                        Expanded(
                            child: Text(labelHari(e.value.first.tanggal),
                                style: const TextStyle(fontWeight: FontWeight.w600))),
                        Text(_ringkasHari(e.value), style: const TextStyle(fontSize: 12)),
                      ]),
                    ),
                    for (final t in e.value) TransaksiTile(t),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  String _ringkasHari(List<Transaksi> l) {
    final m = l.where((t) => t.jenis == Jenis.masuk).fold(0, (a, t) => a + t.jumlah);
    final k = l.where((t) => t.jenis == Jenis.keluar).fold(0, (a, t) => a + t.jumlah);
    return [if (m > 0) '+${rupiahPendek(m)}', if (k > 0) '−${rupiahPendek(k)}'].join('  ');
  }
}
