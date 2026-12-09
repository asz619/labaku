import 'package:flutter/material.dart';

import '../pengaturan.dart';
import '../sinkron.dart';
import '../web.dart';
import 'komponen.dart';

/// Profil usaha untuk Info LabaKu: siapa saja, jenis apa, di mana. Semua atas izin pemilik.
class ProfilUsahaLayar extends StatefulWidget {
  const ProfilUsahaLayar({super.key});

  static Future<void> buka(BuildContext context) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfilUsahaLayar()));

  @override
  State<ProfilUsahaLayar> createState() => _ProfilUsahaLayarState();
}

class _ProfilUsahaLayarState extends State<ProfilUsahaLayar> {
  final _nama = TextEditingController(text: Pengaturan.usaha);
  final _kota = TextEditingController(text: Pengaturan.kota);
  final _deskripsi = TextEditingController(text: Pengaturan.deskripsiUsaha);
  final _wa = TextEditingController(text: Pengaturan.waUsaha);
  String _jenis = jenisUsahaPilihan.contains(Pengaturan.jenisUsaha) ? Pengaturan.jenisUsaha : '';
  String _provinsi = provinsiPilihan.contains(Pengaturan.provinsi) ? Pengaturan.provinsi : '';
  bool _tampil = Pengaturan.daftarUsaha ? Pengaturan.tampilInfo : true;
  bool _tampilWa = Pengaturan.tampilWa;
  bool _kirimLaba = Pengaturan.kirimLaba;
  bool _proses = false;

  Future<void> _simpan() async {
    if (_nama.text.trim().isEmpty) {
      pesan(context, 'Isi nama usaha dulu');
      return;
    }
    if (_tampil && (_jenis.isEmpty || _provinsi.isEmpty || _kota.text.trim().isEmpty)) {
      pesan(context, 'Agar mudah ditemukan, isi jenis usaha, provinsi, dan kota');
      return;
    }
    if (_tampil && _tampilWa && _wa.text.replaceAll(RegExp(r'\D'), '').length < 9) {
      pesan(context, 'Nomor WhatsApp belum benar');
      return;
    }
    setState(() => _proses = true);
    final ganti = _nama.text.trim() != Pengaturan.usaha;
    Pengaturan.usaha = _nama.text;
    Pengaturan.jenisUsaha = _jenis;
    Pengaturan.provinsi = _provinsi;
    Pengaturan.kota = _kota.text;
    Pengaturan.deskripsiUsaha = _deskripsi.text;
    Pengaturan.waUsaha = _wa.text;
    Pengaturan.tampilInfo = _tampil;
    Pengaturan.tampilWa = _tampilWa;
    Pengaturan.kirimLaba = _kirimLaba;
    Pengaturan.daftarUsaha = true;
    if (ganti) Sinkron.gantiNamaUsaha();
    final ok = await Web.kirimUsaha(paksa: true);
    if (!mounted) return;
    pesan(context, ok ? 'Profil usaha tersimpan' : 'Tersimpan di HP — dikirim otomatis saat tersambung internet');
    Navigator.pop(context);
  }

  Future<void> _berhenti() async {
    final ok = await konfirmasi(context, 'Berhenti mendaftar?',
        'Profil usaha dihapus dari gembalausaha.online dan tidak lagi tampil di Info LabaKu.',
        ya: 'Hapus profil', bahaya: true);
    if (!ok) return;
    setState(() => _proses = true);
    Pengaturan.daftarUsaha = false;
    Pengaturan.tampilInfo = false;
    Pengaturan.kirimLaba = false;
    final terhapus = await Web.hapusUsaha();
    if (!mounted) return;
    pesan(context, terhapus ? 'Profil usaha dihapus dari server' : 'Akan dihapus otomatis saat tersambung internet');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil usaha')),
      body: AbsorbPointer(
        absorbing: _proses,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          if (_proses) const LinearProgressIndicator(),
          TextField(
            controller: _nama,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Nama usaha'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _jenis.isEmpty ? null : _jenis,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Jenis usaha'),
            items: [for (final j in jenisUsahaPilihan) DropdownMenuItem(value: j, child: Text(j))],
            onChanged: (v) => setState(() => _jenis = v ?? ''),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _provinsi.isEmpty ? null : _provinsi,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Provinsi'),
            items: [for (final p in provinsiPilihan) DropdownMenuItem(value: p, child: Text(p))],
            onChanged: (v) => setState(() => _provinsi = v ?? ''),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _kota,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Kota / kabupaten', hintText: 'mis. Bogor'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _deskripsi,
            maxLength: 200,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
                labelText: 'Deskripsi singkat (boleh kosong)', hintText: 'mis. Kue basah & tumpeng, terima pesanan'),
          ),
          const SizedBox(height: 4),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _tampil,
            onChanged: (v) => setState(() => _tampil = v),
            title: const Text('Tampilkan kartu usaha saya di Info LabaKu'),
            subtitle: const Text('Nama, jenis, kota & deskripsi bisa dilihat pengguna LabaKu lain. '
                'Bila dimatikan, usaha hanya dihitung di statistik (tanpa nama).'),
          ),
          if (_tampil) ...[
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _tampilWa,
              onChanged: (v) => setState(() => _tampilWa = v),
              title: const Text('Tampilkan tombol WhatsApp'),
              subtitle: const Text('Pengguna lain bisa menghubungi untuk pesan, kerja sama, atau pasokan.'),
            ),
            if (_tampilWa)
              TextField(
                controller: _wa,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Nomor WhatsApp usaha', hintText: '08xxxxxxxxxx'),
              ),
          ],
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _kirimLaba,
            onChanged: (v) => setState(() => _kirimLaba = v),
            title: const Text('Kirim ringkasan laba bulanan ke admin LabaKu'),
            subtitle: const Text('Hanya total pendapatan, biaya, dan laba per bulan (6 bulan terakhir). '
                'RAHASIA: hanya dilihat admin LabaKu untuk memahami perkembangan usaha pengguna, '
                'tidak pernah ditampilkan ke pengguna lain. Rincian transaksi & saldo tidak dikirim.'),
          ),
          const SizedBox(height: 16),
          Text(
            _kirimLaba
                ? 'Yang dikirim ke gembalausaha.online: isi halaman ini + ringkasan laba bulanan. '
                    'Rincian transaksi dan saldo TIDAK dikirim. Matikan atau hapus kapan saja.'
                : 'Yang dikirim ke gembalausaha.online hanya isi halaman ini. Catatan keuangan, saldo, dan laba '
                    'TIDAK ikut dikirim. Bisa dihapus kapan saja.',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _simpan,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            child: Text(Pengaturan.daftarUsaha ? 'Simpan' : 'Daftarkan usaha'),
          ),
          if (Pengaturan.daftarUsaha) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: _berhenti,
              child: const Text('Berhenti mendaftar & hapus dari server', style: TextStyle(color: Colors.red)),
            ),
          ],
        ]),
      ),
    );
  }
}
