import 'package:flutter/material.dart';

import '../db.dart';
import '../format.dart';
import '../pro.dart';
import 'form_transaksi.dart';
import 'komponen.dart';
import 'pro_layar.dart';
import 'umum.dart';

/// Dompet = tempat uang usaha: kas tunai, rekening bank, e-wallet, QRIS, dll.
class DompetLayar extends StatelessWidget {
  const DompetLayar({super.key});

  static Future<void> _form(BuildContext context, {Dompet? d}) async {
    if (d == null && Db.dompetAktif.length >= Pro.batasDompet && !Pro.i.aktif) {
      await ProLayar.tawarkan(context,
          alasan: 'Versi gratis bisa memakai ${Pro.batasDompet} dompet. '
              'Dengan Pro, pisahkan kas, rekening bank, e-wallet & QRIS sebanyak yang Anda perlu.');
      if (!Pro.i.aktif) return;
    }
    if (!context.mounted) return;
    final nama = TextEditingController(text: d?.nama ?? '');
    final saldo = TextEditingController(text: d == null || d.saldoAwal == 0 ? '' : ribuan(d.saldoAwal));
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(d == null ? 'Tambah dompet' : 'Ubah dompet'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nama,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nama', hintText: 'mis. Rekening BRI, QRIS, DANA'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: saldo,
              keyboardType: TextInputType.number,
              inputFormatters: [RibuanFormatter()],
              decoration: const InputDecoration(
                labelText: 'Saldo awal',
                prefixText: 'Rp ',
                helperText: 'Isi saldo saat mulai memakai LabaKu',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true || nama.text.trim().isEmpty) return;
    await Db.simpanDompet(Dompet(id: d?.id, nama: nama.text, saldoAwal: angka(saldo.text), arsip: d?.arsip ?? false));
  }

  static Future<void> _hapus(BuildContext context, Dompet d) async {
    if (Db.dompetAktif.length <= 1) {
      pesan(context, 'Minimal harus ada satu dompet.');
      return;
    }
    if (!await konfirmasi(context, 'Hapus ${d.nama}?',
        'Bila sudah ada transaksi, dompet hanya disembunyikan agar riwayat & laporan tetap utuh.',
        ya: 'Hapus', bahaya: true)) {
      return;
    }
    final dihapus = await Db.hapusDompet(d);
    if (context.mounted) pesan(context, dihapus ? 'Dompet dihapus' : 'Dompet disembunyikan');
  }

  /// Samakan saldo dengan uang yang benar-benar ada (selisih dicatat sebagai transaksi).
  static Future<void> _sesuaikan(BuildContext context, Dompet d) async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (x) => AlertDialog(
        title: Text('Hitung ulang ${d.nama}'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Saldo di aplikasi: ${rupiah(d.saldo)}'),
          const SizedBox(height: 12),
          TextField(
            controller: c,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [RibuanFormatter()],
            decoration: const InputDecoration(labelText: 'Uang yang ada sebenarnya', prefixText: 'Rp '),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(x, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(x, true), child: const Text('Sesuaikan')),
        ],
      ),
    );
    if (ok != true || c.text.isEmpty) return;
    final selisih = angka(c.text) - d.saldo;
    if (selisih == 0) return;
    // Selisih kas dicatat di kategori "lain-lain" agar tetap masuk laporan.
    final jenis = selisih > 0 ? Jenis.masuk : Jenis.keluar;
    final kat = Db.kategoriJenis(jenis).where((k) => k.kelompok != Kelompok.nonLaba).toList();
    final pilih = kat.isEmpty ? null : kat.last;
    await Db.simpanTransaksi(Transaksi(
      tanggal: DateTime.now(),
      jenis: jenis,
      jumlah: selisih.abs(),
      kategoriId: pilih?.id,
      dompetId: d.id!,
      catatan: 'Selisih hitung kas',
    ));
    if (context.mounted) pesan(context, 'Selisih ${rupiah(selisih)} dicatat');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dompet & rekening')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _form(context),
        icon: const Icon(Icons.add),
        label: const Text('Dompet'),
      ),
      body: DengarData(
        builder: (c) => ListView(
          padding: const EdgeInsets.only(bottom: 88),
          children: [
            ListTile(
              title: const Text('Total saldo'),
              trailing: Text(rupiah(Db.totalSaldo),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ),
            const Divider(height: 1),
            for (final d in Db.dompetAktif)
              ListTile(
                leading: const CircleAvatar(child: Icon(Icons.account_balance_wallet_outlined)),
                title: Text(d.nama),
                subtitle: Text(rupiah(d.saldo)),
                trailing: PopupMenuButton<String>(
                  onSelected: (v) {
                    switch (v) {
                      case 'ubah':
                        _form(context, d: d);
                      case 'hitung':
                        _sesuaikan(context, d);
                      case 'pindah':
                        FormTransaksi.buka(context, jenis: Jenis.pindah);
                      case 'hapus':
                        _hapus(context, d);
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'ubah', child: Text('Ubah nama / saldo awal')),
                    const PopupMenuItem(value: 'hitung', child: Text('Hitung ulang (cocokkan uang)')),
                    if (Db.dompetAktif.length > 1)
                      const PopupMenuItem(value: 'pindah', child: Text('Pindah dana')),
                    const PopupMenuItem(value: 'hapus', child: Text('Hapus')),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Tips: buat dompet terpisah untuk kas tunai, rekening bank, dan e-wallet/QRIS. '
                'Saat uang disetor ke bank, pakai "Pindah dana" — tidak dihitung sebagai pendapatan. '
                'Gratis: ${Pro.batasDompet} dompet.',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
