import 'package:flutter/material.dart';

import '../db.dart';
import '../pro.dart';
import 'komponen.dart';
import 'pro_layar.dart';
import 'umum.dart';

/// Atur kategori pemasukan / pengeluaran. Ubah & hapus gratis, tambah kategori baru = Pro.
class KategoriLayar extends StatefulWidget {
  final String jenis;
  const KategoriLayar({super.key, this.jenis = Jenis.keluar});

  @override
  State<KategoriLayar> createState() => _KategoriLayarState();
}

class _KategoriLayarState extends State<KategoriLayar> {
  late String _jenis = widget.jenis == Jenis.pindah ? Jenis.keluar : widget.jenis;

  static const _emoji = [
    '🛒', '🧰', '➕', '💼', '🏦', '📦', '👷', '🏠', '💡', '🚚', '📶', '📣', '🔧', '🧾', '💸', '👛',
    '🍚', '☕', '🍜', '🥤', '🧁', '👕', '✂️', '🛵', '⛽', '🧴', '📱', '💊', '🎁', '🐔', '🌾', '🏷️',
  ];

  Future<void> _form({Kategori? k}) async {
    if (k == null && !Pro.i.aktif) {
      await ProLayar.tawarkan(context,
          alasan: 'Menambah kategori sendiri (mis. per menu atau per produk) adalah fitur LabaKu Pro. '
              'Kategori bawaan tetap bisa diubah namanya secara gratis.');
      if (!Pro.i.aktif || !mounted) return;
    }
    final nama = TextEditingController(text: k?.nama ?? '');
    var emoji = k?.emoji ?? '🏷️';
    var kelompok = k?.kelompok ?? (_jenis == Jenis.masuk ? Kelompok.pendapatan : Kelompok.operasional);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(k == null ? 'Kategori baru' : 'Ubah kategori'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nama,
                  autofocus: k == null,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Nama kategori'),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final e in _emoji)
                      InkWell(
                        onTap: () => set(() => emoji = e),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            border: Border.all(color: emoji == e ? Colors.blue : Colors.transparent, width: 2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(e, style: const TextStyle(fontSize: 20)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('Masuk laporan sebagai:', style: TextStyle(fontWeight: FontWeight.bold)),
                for (final g in _jenis == Jenis.masuk
                    ? [Kelompok.pendapatan, Kelompok.nonLaba]
                    : [Kelompok.hpp, Kelompok.operasional, Kelompok.nonLaba])
                  RadioListTile<String>(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    value: g,
                    groupValue: kelompok,
                    title: Text(Kelompok.label(g)),
                    onChanged: (v) => set(() => kelompok = v!),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Simpan')),
          ],
        ),
      ),
    );
    if (ok != true || nama.text.trim().isEmpty) return;
    await Db.simpanKategori(Kategori(
      id: k?.id,
      nama: nama.text,
      emoji: emoji,
      jenis: _jenis,
      kelompok: kelompok,
    ));
  }

  Future<void> _hapus(Kategori k) async {
    if (Db.kategoriJenis(_jenis).length <= 1) {
      pesan(context, 'Minimal harus ada satu kategori.');
      return;
    }
    if (!await konfirmasi(context, 'Hapus "${k.nama}"?',
        'Bila sudah dipakai, kategori hanya disembunyikan agar laporan lama tetap benar.',
        ya: 'Hapus', bahaya: true)) {
      return;
    }
    await Db.hapusKategori(k);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kategori')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _form(),
        icon: const Icon(Icons.add),
        label: Text(Pro.i.aktif ? 'Kategori' : 'Kategori • Pro'),
      ),
      body: DengarData(
        builder: (c) {
          final daftar = Db.kategoriJenis(_jenis);
          return ListView(
            padding: const EdgeInsets.only(bottom: 88),
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: Jenis.masuk, label: Text('Pemasukan')),
                    ButtonSegment(value: Jenis.keluar, label: Text('Pengeluaran')),
                  ],
                  selected: {_jenis},
                  onSelectionChanged: (s) => setState(() => _jenis = s.first),
                ),
              ),
              for (final k in daftar)
                ListTile(
                  leading: Text(k.emoji, style: const TextStyle(fontSize: 24)),
                  title: Text(k.nama),
                  subtitle: Text(Kelompok.label(k.kelompok)),
                  onTap: () => _form(k: k),
                  trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _hapus(k)),
                ),
            ],
          );
        },
      ),
    );
  }
}
