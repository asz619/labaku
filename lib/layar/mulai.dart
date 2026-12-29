import 'package:flutter/material.dart';

import '../cadangan.dart';
import '../db.dart';
import '../format.dart';
import '../pengaturan.dart';
import '../tema.dart';
import '../web.dart';
import 'komponen.dart';
import 'rumah.dart';
import 'sinkron_layar.dart';

/// Layar pertama kali: nama usaha & uang kas yang ada sekarang. Satu layar, langsung pakai.
class Mulai extends StatefulWidget {
  const Mulai({super.key});

  @override
  State<Mulai> createState() => _MulaiState();
}

class _MulaiState extends State<Mulai> {
  final _usaha = TextEditingController();
  final _kas = TextEditingController();
  String _jenis = '';
  bool _daftar = false;
  bool _memulihkan = false;

  Future<void> _lanjut() async {
    Pengaturan.usaha = _usaha.text;
    Pengaturan.jenisUsaha = _jenis;
    Pengaturan.daftarUsaha = _daftar && _usaha.text.trim().isNotEmpty;
    Pengaturan.tampilInfo = Pengaturan.daftarUsaha;
    final kas = Db.dompetAktif.isEmpty ? null : Db.dompetAktif.first;
    if (kas != null) {
      kas.saldoAwal = angka(_kas.text);
      await Db.simpanDompet(kas);
    }
    Pengaturan.sudahMulai = true;
    Web.kirimUsaha(); // tidak ditunggu; dicoba ulang otomatis bila belum tersambung
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const Rumah()));
  }

  /// Ganti HP / pasang ulang: ambil semua data dari file cadangan, tanpa isian awal.
  Future<void> _pulihkan() async {
    if (_memulihkan) return;
    setState(() => _memulihkan = true);
    try {
      final m = await Cadangan.pilihFile();
      if (m == null) return; // batal memilih file
      await Cadangan.pulihkan(m);
      Pengaturan.sudahMulai = true;
      if (!mounted) return;
      pesan(context, 'Data berhasil dipulihkan');
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const Rumah()));
    } catch (_) {
      if (mounted) {
        pesan(context, 'Gagal memulihkan. Pastikan memilih file cadangan LabaKu (labaku-cadangan-….json).');
      }
    } finally {
      if (mounted) setState(() => _memulihkan = false);
    }
  }

  /// HP kasir: lewati isian awal, langsung ke layar gabung usaha.
  void _gabung() {
    Pengaturan.sudahMulai = true;
    final nav = Navigator.of(context);
    nav.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const Rumah()), (_) => false);
    nav.push(MaterialPageRoute(builder: (_) => const SinkronLayar()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const SizedBox(height: 24),
                  const Text('📒', style: TextStyle(fontSize: 56)),
                  const SizedBox(height: 8),
                  const Text('Selamat datang di LabaKu',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: warnaUtama)),
                  const SizedBox(height: 8),
                  const Text(
                      'Catat uang masuk & keluar usaha, langsung tahu untung atau rugi. '
                      'Semua data tersimpan di HP ini — tanpa daftar, tanpa internet.'),
                  const SizedBox(height: 20),
                  Card(
                    margin: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      leading: const Icon(Icons.restore, color: warnaUtama),
                      title: const Text('Sudah punya cadangan?'),
                      subtitle: const Text('Ganti HP atau pasang ulang: pulihkan data dari file cadangan.'),
                      trailing: _memulihkan
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.chevron_right),
                      onTap: _memulihkan ? null : _pulihkan,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text('Atau mulai catatan baru', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _usaha,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                        labelText: 'Nama usaha', hintText: 'mis. Warung Bu Sri'),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _kas,
                    keyboardType: TextInputType.number,
                    inputFormatters: [RibuanFormatter()],
                    decoration: const InputDecoration(
                      labelText: 'Uang kas usaha saat ini (boleh kosong)',
                      prefixText: 'Rp ',
                      helperMaxLines: 2,
                      helperText: 'Uang tunai di laci/dompet usaha sekarang. Bisa diubah nanti.',
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _jenis.isEmpty ? null : _jenis,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Jenis usaha (boleh kosong)'),
                    items: [for (final j in jenisUsahaPilihan) DropdownMenuItem(value: j, child: Text(j))],
                    onChanged: (v) => setState(() => _jenis = v ?? ''),
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _daftar,
                    onChanged: (v) => setState(() => _daftar = v ?? false),
                    title: const Text('Tampilkan usaha saya di Info LabaKu'),
                    subtitle: const Text(
                        'Opsional. Nama & jenis usaha bisa dilihat pengguna LabaKu lain — catatan keuangan '
                        'tetap di HP ini. Lengkapi kota & WhatsApp, atau hapus, kapan saja di Pengaturan.'),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _memulihkan ? null : _gabung,
                    icon: const Icon(Icons.qr_code_2),
                    label: const Text('Saya kasir / punya kode undangan'),
                  ),
                ],
              ),
            ),
            TombolBawah(label: 'Mulai mencatat', ikon: Icons.arrow_forward, onPressed: _memulihkan ? null : _lanjut),
          ],
        ),
      ),
    );
  }
}
