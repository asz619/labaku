import 'package:flutter/material.dart';

import '../db.dart';
import '../format.dart';
import '../pengaturan.dart';
import '../tema.dart';
import 'form_transaksi.dart';

/// Membangun ulang anaknya setiap data berubah.
class DengarData extends StatelessWidget {
  final Widget Function(BuildContext) builder;
  const DengarData({super.key, required this.builder});

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<int>(valueListenable: Db.berubah, builder: (c, _, __) => builder(c));
}

/// Angka rupiah yang bisa disembunyikan (pengaturan "sembunyikan saldo").
String rpTampil(int n, {bool rahasia = false}) =>
    rahasia && Pengaturan.sembunyiSaldo ? 'Rp •••••' : rupiah(n);

Color warnaJenis(String jenis) => switch (jenis) {
      Jenis.masuk => warnaMasuk,
      Jenis.keluar => warnaKeluar,
      _ => warnaPindah,
    };

/// Satu baris transaksi. Ketuk untuk mengubah.
class TransaksiTile extends StatelessWidget {
  final Transaksi t;
  final bool tampilTanggal;
  const TransaksiTile(this.t, {super.key, this.tampilTanggal = false});

  @override
  Widget build(BuildContext context) {
    final k = Db.kategori[t.kategoriId];
    final pindah = t.jenis == Jenis.pindah;
    final judul = pindah
        ? 'Pindah ke ${Db.dompet[t.dompetTujuanId]?.nama ?? '?'}'
        : (k?.nama ?? 'Tanpa kategori');
    final sub = [
      if (tampilTanggal) tgl(t.tanggal),
      if (Db.dompetAktif.length > 1 || pindah) Db.dompet[t.dompetId]?.nama ?? '',
      if (t.catatan.isNotEmpty) t.catatan,
    ].where((s) => s.isNotEmpty).join(' • ');
    final tanda = t.jenis == Jenis.masuk ? '+' : (t.jenis == Jenis.keluar ? '−' : '');
    return ListTile(
      onTap: () => FormTransaksi.buka(context, ubah: t),
      leading: CircleAvatar(
        backgroundColor: warnaJenis(t.jenis).withValues(alpha: .12),
        child: Text(pindah ? '🔁' : (k?.emoji ?? '🏷️'), style: const TextStyle(fontSize: 20)),
      ),
      title: Text(judul, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: sub.isEmpty ? null : Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Text('$tanda${rupiah(t.jumlah)}',
          style: TextStyle(fontWeight: FontWeight.w600, color: warnaJenis(t.jenis), fontSize: 15)),
    );
  }
}

/// Pemilih bulan: ‹ November 2026 ›
class PemilihBulan extends StatelessWidget {
  final DateTime bulan;
  final ValueChanged<DateTime> ubah;
  final String Function(DateTime)? label;
  final int langkah; // 1 = per bulan, 12 = per tahun
  const PemilihBulan(
      {super.key, required this.bulan, required this.ubah, this.label, this.langkah = 1});

  @override
  Widget build(BuildContext context) {
    final sekarang = DateTime.now();
    final bisaMaju = DateTime(bulan.year, bulan.month + langkah).isBefore(DateTime(sekarang.year, sekarang.month + 1));
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
            onPressed: () => ubah(DateTime(bulan.year, bulan.month - langkah)),
            icon: const Icon(Icons.chevron_left)),
        Text((label ?? namaBulan)(bulan), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        IconButton(
            onPressed: bisaMaju ? () => ubah(DateTime(bulan.year, bulan.month + langkah)) : null,
            icon: const Icon(Icons.chevron_right)),
      ],
    );
  }
}

/// Kotak ringkasan kecil: judul + angka.
class KotakAngka extends StatelessWidget {
  final String judul;
  final int nilai;
  final Color warna;
  final bool rahasia;
  const KotakAngka(this.judul, this.nilai, this.warna, {super.key, this.rahasia = false});

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: warna.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(judul, style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(rpTampil(nilai, rahasia: rahasia),
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: warna)),
              ),
            ],
          ),
        ),
      );
}
