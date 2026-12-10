import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../format.dart';
import '../pengaturan.dart';
import '../pro.dart';
import '../sinkron.dart';
import 'komponen.dart';
import 'pro_layar.dart';

/// Pakai satu usaha di beberapa HP (pemilik & kasir), lewat gembalausaha.online.
class SinkronLayar extends StatefulWidget {
  const SinkronLayar({super.key});

  @override
  State<SinkronLayar> createState() => _SinkronLayarState();
}

class _SinkronLayarState extends State<SinkronLayar> {
  bool _proses = false;
  Future<List<Map<String, dynamic>>>? _perangkat;

  @override
  void initState() {
    super.initState();
    _muatPerangkat();
  }

  void _muatPerangkat() {
    _perangkat = Sinkron.pemilik ? Sinkron.daftarPerangkat() : null;
  }

  Future<void> _jalan(Future<void> Function() kerja) async {
    setState(() => _proses = true);
    try {
      await kerja();
    } catch (e) {
      if (mounted) pesan(context, '$e');
    }
    if (mounted) {
      setState(() {
        _proses = false;
        _muatPerangkat();
      });
    }
  }

  /// Nama HP ini, agar pemilik bisa membedakan di daftar perangkat.
  Future<bool> _namaHp(String saran) async {
    final c = TextEditingController(text: Pengaturan.namaPerangkat.isEmpty ? saran : Pengaturan.namaPerangkat);
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Nama HP ini'),
        content: TextField(
          controller: c,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(helperText: 'Mis. HP Bu Sari, HP Kasir Depan'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Lanjut')),
        ],
      ),
    );
    if (ok != true || c.text.trim().isEmpty) return false;
    Pengaturan.namaPerangkat = c.text;
    return true;
  }

  Future<void> _buat() async {
    if (!Pro.i.milikSendiri) {
      await ProLayar.tawarkan(context, alasan: 'Pakai di banyak HP adalah fitur LabaKu Pro');
      if (!Pro.i.milikSendiri) return;
    }
    if (!mounted || !await _namaHp('HP Pemilik')) return;
    await _jalan(() async {
      final kode = await Sinkron.buatUsaha();
      if (mounted) await _tampilKodePulih(kode, baru: true);
    });
  }

  Future<void> _gabung({required bool pemulihan}) async {
    final c = TextEditingController();
    final kode = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(pemulihan ? 'Kode pemulihan pemilik' : 'Kode undangan'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: c,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(hintText: pemulihan ? 'XXXX-XXXX-XXXX-XXXX' : '8 huruf dari HP pemilik'),
          ),
          const SizedBox(height: 12),
          const Text('Semua catatan yang sekarang ada di HP ini akan DIGANTI dengan data usaha tersebut.',
              style: TextStyle(color: Colors.red)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(d, c.text.trim()), child: const Text('Gabung')),
        ],
      ),
    );
    if (kode == null || kode.isEmpty || !mounted) return;
    if (!await _namaHp(pemulihan ? 'HP Pemilik' : 'HP Kasir')) return;
    await _jalan(() async {
      final lengkap = await Sinkron.gabung(kode, pemulihan: pemulihan);
      if (!mounted) return;
      pesan(context,
          lengkap ? 'Tersambung ke ${Pengaturan.usaha}' : 'Tersambung. Data masih dimuat — pastikan internet menyala.');
    });
  }

  Future<void> _undang() async {
    final peran = await showModalBottomSheet<String>(
      context: context,
      builder: (d) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const ListTile(title: Text('Undang HP sebagai…', style: TextStyle(fontWeight: FontWeight.bold))),
          ListTile(
            leading: const Icon(Icons.point_of_sale),
            title: const Text('Kasir'),
            subtitle: const Text('Hanya mencatat uang masuk/keluar. Tidak melihat saldo, laba & laporan.'),
            onTap: () => Navigator.pop(d, 'kasir'),
          ),
          ListTile(
            leading: const Icon(Icons.admin_panel_settings_outlined),
            title: const Text('Pemilik'),
            subtitle: const Text('Akses penuh, mis. untuk pasangan / rekan usaha.'),
            onTap: () => Navigator.pop(d, 'pemilik'),
          ),
        ]),
      ),
    );
    if (peran == null) return;
    await _jalan(() async {
      final kode = await Sinkron.undang(peran);
      if (!mounted) return;
      final tampil = '${kode.substring(0, 4)}-${kode.substring(4)}';
      await showDialog<void>(
        context: context,
        builder: (d) => AlertDialog(
          title: Text('Kode undangan ${peran == 'kasir' ? 'kasir' : 'pemilik'}'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            SelectableText(tampil, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, letterSpacing: 2)),
            const SizedBox(height: 12),
            const Text('Di HP satunya: pasang LabaKu › Pengaturan › Pakai di banyak HP › Gabung dengan kode. '
                'Kode berlaku 24 jam dan hanya untuk satu HP.'),
          ]),
          actions: [
            TextButton(
              onPressed: () => Share.share('Kode undangan LabaKu untuk ${Pengaturan.usaha}: $tampil\n'
                  'Buka LabaKu › Pengaturan › Pakai di banyak HP › Gabung dengan kode. Berlaku 24 jam.'),
              child: const Text('Kirim ke WA'),
            ),
            FilledButton(onPressed: () => Navigator.pop(d), child: const Text('Selesai')),
          ],
        ),
      );
    });
  }

  Future<void> _tampilKodePulih(String kode, {bool baru = false}) => showDialog<void>(
        context: context,
        builder: (d) => AlertDialog(
          title: Text(baru ? 'Usaha bersama aktif' : 'Kode pemulihan'),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Simpan kode ini baik-baik (foto / catat). Bila HP pemilik hilang atau rusak, '
                'kode ini satu-satunya cara masuk lagi sebagai pemilik:'),
            const SizedBox(height: 12),
            SelectableText(kode, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 1)),
          ]),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: kode));
                pesan(context, 'Kode disalin');
              },
              child: const Text('Salin'),
            ),
            FilledButton(onPressed: () => Navigator.pop(d), child: const Text('Sudah saya simpan')),
          ],
        ),
      );

  Future<void> _cabut(Map<String, dynamic> p) async {
    final ok = await konfirmasi(context, 'Keluarkan ${p['nama']}?',
        'HP itu tidak bisa lagi melihat atau mencatat data usaha ini.', ya: 'Keluarkan', bahaya: true);
    if (ok) await _jalan(() => Sinkron.cabut(p['id'] as int));
  }

  Future<void> _keluar() async {
    final kasir = Sinkron.kasir;
    final ok = await konfirmasi(
        context,
        'Keluar dari usaha bersama?',
        kasir
            ? 'Data usaha akan dihapus dari HP ini. Catatan yang sudah terkirim tetap aman di HP pemilik.'
            : 'HP ini berhenti sinkron. Data yang sudah ada tetap tersimpan di HP ini.',
        ya: 'Keluar',
        bahaya: true);
    if (!ok) return;
    await _jalan(() => Sinkron.keluar(hapusData: kasir));
  }

  Future<void> _hapusServer() async {
    final ok = await konfirmasi(
        context,
        'Hapus data usaha dari server?',
        'Semua catatan usaha ini dihapus PERMANEN dari gembalausaha.online dan semua HP lain terputus. '
            'Data di HP ini tetap ada. Tidak bisa dibatalkan.',
        ya: 'Hapus dari server',
        bahaya: true);
    if (!ok) return;
    await _jalan(() async {
      await Sinkron.hapusDariServer();
      if (mounted) pesan(context, 'Data usaha sudah dihapus dari server');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pakai di banyak HP')),
      body: AbsorbPointer(
        absorbing: _proses,
        child: Stack(children: [
          Sinkron.aktif ? _tersambung() : _belum(),
          if (_proses) const LinearProgressIndicator(),
        ]),
      ),
    );
  }

  Widget _belum() => ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Satu usaha, banyak HP', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('Pemilik dan kasir mencatat di HP masing-masing, dan semua catatan otomatis bergabung '
            'lewat gembalausaha.online. Tetap bisa mencatat tanpa internet — dikirim saat tersambung.'),
        const SizedBox(height: 8),
        Text('• Kasir hanya bisa mencatat, tidak melihat saldo, laba & laporan.\n'
            '• Butuh LabaKu Pro di HP pemilik. HP kasir tidak perlu berlangganan.\n'
            '• Data keuangan usaha disimpan di server gembalausaha.online agar bisa dibagi antar HP.',
            style: TextStyle(color: Colors.grey.shade700)),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _buat,
          icon: const Icon(Icons.storefront),
          label: const Text('Saya pemilik: aktifkan untuk usaha ini'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => _gabung(pemulihan: false),
          icon: const Icon(Icons.qr_code_2),
          label: const Text('Gabung dengan kode undangan'),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => _gabung(pemulihan: true),
          child: const Text('HP pemilik hilang? Masuk dengan kode pemulihan'),
        ),
      ]);

  Widget _tersambung() {
    final terakhir = Pengaturan.sinkronTerakhir;
    return RefreshIndicator(
      onRefresh: () async {
        await Sinkron.jalankan();
        if (mounted) setState(_muatPerangkat);
      },
      child: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
        ListTile(
          leading: const Icon(Icons.storefront, size: 32),
          title: Text(Pengaturan.usaha, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text('HP ini: ${Pengaturan.namaPerangkat} (${Sinkron.kasir ? 'kasir' : 'pemilik'})'),
        ),
        ValueListenableBuilder(
          valueListenable: Sinkron.status,
          builder: (c, s, _) => ListTile(
            leading: Icon(s.isEmpty ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
                color: s.isEmpty ? Colors.green : Colors.orange),
            title: Text(s.isEmpty ? 'Tersinkron' : s),
            subtitle: Text(terakhir == 0
                ? 'Belum pernah'
                : 'Terakhir: ${tglJam(DateTime.fromMillisecondsSinceEpoch(terakhir))}'),
            trailing: IconButton(
              tooltip: 'Sinkron sekarang',
              icon: const Icon(Icons.sync),
              onPressed: () => _jalan(Sinkron.jalankan),
            ),
          ),
        ),
        if (Sinkron.pemilik) ...[
          const Divider(),
          ListTile(
            leading: const Icon(Icons.person_add_alt_1),
            title: const Text('Undang HP lain'),
            subtitle: const Text('Buat kode untuk kasir atau pemilik lain'),
            onTap: _undang,
          ),
          if (Pengaturan.kodePulih.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.key_outlined),
              title: const Text('Lihat kode pemulihan'),
              onTap: () => _tampilKodePulih(Pengaturan.kodePulih),
            ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text('HP yang tergabung', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _perangkat,
            builder: (c, s) {
              if (s.hasError) return ListTile(title: Text('${s.error}'));
              if (!s.hasData) return const Padding(padding: EdgeInsets.all(16), child: LinearProgressIndicator());
              return Column(children: [
                for (final p in s.data!)
                  ListTile(
                    leading: Icon(p['peran'] == 'kasir' ? Icons.point_of_sale : Icons.admin_panel_settings_outlined),
                    title: Text('${p['nama']}${p['ini'] == true ? ' (HP ini)' : ''}'),
                    subtitle: Text('${p['peran']} · aktif ${_waktu(p['terakhir'])}'),
                    trailing: p['ini'] == true
                        ? null
                        : IconButton(
                            tooltip: 'Keluarkan',
                            icon: const Icon(Icons.person_remove_outlined),
                            onPressed: () => _cabut(p),
                          ),
                  ),
              ]);
            },
          ),
        ],
        const Divider(),
        ListTile(
          leading: const Icon(Icons.logout, color: Colors.red),
          title: const Text('Keluar dari usaha bersama', style: TextStyle(color: Colors.red)),
          onTap: _keluar,
        ),
        if (Sinkron.pemilik)
          ListTile(
            leading: const Icon(Icons.delete_forever, color: Colors.red),
            title: const Text('Hapus data usaha dari server', style: TextStyle(color: Colors.red)),
            subtitle: const Text('Menghapus semua catatan di gembalausaha.online. Data di HP ini tetap.'),
            onTap: _hapusServer,
          ),
      ]),
    );
  }

  String _waktu(Object? s) {
    final t = DateTime.tryParse('${s ?? ''}');
    return t == null ? '-' : tglJam(t);
  }
}
