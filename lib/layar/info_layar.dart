import 'dart:math';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../pengaturan.dart';
import '../tema.dart';
import '../web.dart';
import 'komponen.dart';
import 'profil_usaha_layar.dart';

/// Info Usaha: siapa saja yang memakai LabaKu, jenis apa, di mana — dan bisa saling terhubung.
class InfoLayar extends StatefulWidget {
  const InfoLayar({super.key});

  @override
  State<InfoLayar> createState() => _InfoLayarState();
}

class _InfoLayarState extends State<InfoLayar> {
  String _provinsi = Pengaturan.provinsi;
  String _jenis = '';
  String _cari = '';
  final _kolomCari = TextEditingController();

  Map<String, dynamic>? _ringkas;
  final _usaha = <Map<String, dynamic>>[];
  int _hal = 0;
  bool _lagi = false;
  bool _memuat = false;
  String? _galat;
  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat({bool tambah = false}) async {
    if (_memuat) return;
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      final hal = tambah ? _hal + 1 : 0;
      final r = await Web.info(
          ringkas: !tambah, provinsi: _provinsi, jenis: _jenis, cari: _cari, hal: hal);
      if (!mounted) return;
      setState(() {
        if (!tambah) {
          _ringkas = r;
          _usaha.clear();
        }
        _usaha.addAll([for (final e in r['usaha'] as List? ?? const []) Map<String, dynamic>.from(e as Map)]);
        _hal = hal;
        _lagi = r['lagi'] == true;
      });
    } catch (e) {
      if (mounted) setState(() => _galat = '$e');
    }
    if (mounted) setState(() => _memuat = false);
  }

  void _saring({String? provinsi, String? jenis}) {
    setState(() {
      if (provinsi != null) _provinsi = provinsi;
      if (jenis != null) _jenis = jenis;
    });
    _muat();
  }

  Future<void> _wa(Map<String, dynamic> u) async {
    final teks = Uri.encodeComponent('Halo ${u['nama']}, saya lihat usaha Anda di Info LabaKu.');
    final ok = await launchUrl(Uri.parse('https://wa.me/${u['wa']}?text=$teks'), mode: LaunchMode.externalApplication);
    if (!ok && mounted) pesan(context, 'WhatsApp tidak bisa dibuka');
  }

  Future<void> _laporkan(Map<String, dynamic> u) async {
    const alasan = ['Usaha palsu / tidak ada', 'Penipuan', 'Isi tidak pantas', 'Nomor WA salah / mengganggu'];
    final pilih = await showModalBottomSheet<String>(
      context: context,
      builder: (d) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: Text('Laporkan ${u['nama']}', style: const TextStyle(fontWeight: FontWeight.bold))),
          for (final a in alasan) ListTile(title: Text(a), onTap: () => Navigator.pop(d, a)),
        ]),
      ),
    );
    if (pilih == null) return;
    final ok = await Web.laporkan(u['no'] as int, pilih);
    if (!mounted) return;
    pesan(context, ok ? 'Terima kasih, laporan akan diperiksa admin.' : 'Gagal mengirim laporan. Coba lagi nanti.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Info Usaha'),
        actions: [IconButton(tooltip: 'Muat ulang', icon: const Icon(Icons.refresh), onPressed: _muat)],
      ),
      body: RefreshIndicator(
        onRefresh: _muat,
        child: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
          if (_memuat) const LinearProgressIndicator(),
          if (!Pengaturan.daftarUsaha || !Pengaturan.tampilInfo) _ajakTampil(),
          if (_galat != null && _ringkas == null)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Column(children: [
                const Icon(Icons.cloud_off_outlined, size: 48, color: Colors.grey),
                const SizedBox(height: 8),
                Text(_galat!, textAlign: TextAlign.center),
                TextButton(onPressed: _muat, child: const Text('Coba lagi')),
              ]),
            ),
          if (_ringkas != null) ..._isi(_ringkas!),
        ]),
      ),
    );
  }

  Widget _ajakTampil() => Card(
        margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        color: warnaUtama.withValues(alpha: .08),
        child: ListTile(
          leading: const Icon(Icons.storefront, color: warnaUtama),
          title: const Text('Tampilkan usaha Anda di sini'),
          subtitle: const Text('Agar ditemukan pembeli, pemasok & sesama pelaku usaha.'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () async {
            await ProfilUsahaLayar.buka(context);
            if (mounted) _muat();
          },
        ),
      );

  List<Widget> _isi(Map<String, dynamic> r) {
    List<(String, int)> daftar(String k) =>
        [for (final e in r[k] as List? ?? const []) ('${(e as Map)['label']}', (e['n'] as num).toInt())];
    final perJenis = daftar('per_jenis');
    final perWilayah = _provinsi.isEmpty ? daftar('per_provinsi') : daftar('per_kota');
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Row(children: [
          _angka('${r['total'] ?? 0}', 'usaha memakai LabaKu'),
          const SizedBox(width: 8),
          _angka('+${r['baru_30_hari'] ?? 0}', 'bergabung 30 hari terakhir'),
        ]),
      ),
      if (perJenis.isNotEmpty) ...[
        _judul('Jenis usaha terbanyak'),
        _batang(perJenis.take(6).toList(), (l) => _saring(jenis: _jenis == l ? '' : l), pilih: _jenis),
      ],
      if (perWilayah.isNotEmpty) ...[
        _judul(_provinsi.isEmpty ? 'Sebaran per provinsi' : 'Sebaran per kota di $_provinsi'),
        _batang(perWilayah.take(8).toList(), _provinsi.isEmpty ? (l) => _saring(provinsi: l) : null),
      ],
      _judul('Daftar usaha'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(children: [
          Row(children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                key: ValueKey('p$_provinsi'),
                value: _provinsi,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Provinsi', isDense: true),
                items: [
                  const DropdownMenuItem(value: '', child: Text('Semua')),
                  for (final p in provinsiPilihan) DropdownMenuItem(value: p, child: Text(p)),
                ],
                onChanged: (v) => _saring(provinsi: v ?? ''),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: DropdownButtonFormField<String>(
                key: ValueKey('j$_jenis'),
                value: _jenis,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Jenis', isDense: true),
                items: [
                  const DropdownMenuItem(value: '', child: Text('Semua')),
                  for (final j in jenisUsahaPilihan) DropdownMenuItem(value: j, child: Text(j)),
                ],
                onChanged: (v) => _saring(jenis: v ?? ''),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          TextField(
            controller: _kolomCari,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Cari nama atau produk…',
              isDense: true,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _cari.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _kolomCari.clear();
                        _cari = '';
                        _muat();
                      }),
            ),
            onSubmitted: (v) {
              _cari = v.trim();
              _muat();
            },
          ),
        ]),
      ),
      const SizedBox(height: 8),
      if (_usaha.isEmpty && !_memuat)
        const Padding(
          padding: EdgeInsets.all(24),
          child: Text('Belum ada usaha yang tampil untuk pilihan ini.',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
        ),
      for (final u in _usaha) _kartu(u),
      if (_lagi)
        Padding(
          padding: const EdgeInsets.all(16),
          child: OutlinedButton(onPressed: () => _muat(tambah: true), child: const Text('Muat lebih banyak')),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Text(
          'Info ini dari usaha yang memilih tampil. LabaKu tidak memeriksa setiap usaha — '
          'berhati-hatilah sebelum bertransaksi, dan laporkan yang mencurigakan.',
          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
        ),
      ),
    ];
  }

  Widget _angka(String angka, String label) => Expanded(
        child: Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(angka, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: warnaUtama)),
              Text(label, style: const TextStyle(fontSize: 12)),
            ]),
          ),
        ),
      );

  Widget _judul(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
      );

  /// Grafik batang mendatar; ketuk baris untuk menyaring (bila [ketuk] ada).
  Widget _batang(List<(String, int)> data, void Function(String)? ketuk, {String pilih = ''}) {
    final maks = data.map((e) => e.$2).fold<int>(1, max);
    return Column(children: [
      for (final (label, n) in data)
        InkWell(
          onTap: ketuk == null ? null : () => ketuk(label),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(children: [
              SizedBox(
                width: 130,
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, fontWeight: label == pilih ? FontWeight.bold : null)),
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: n / maks,
                    minHeight: 10,
                    color: label == pilih ? warnaLaba : warnaUtama,
                    backgroundColor: warnaUtama.withValues(alpha: .08),
                  ),
                ),
              ),
              SizedBox(width: 44, child: Text('$n', textAlign: TextAlign.right, style: const TextStyle(fontSize: 13))),
            ]),
          ),
        ),
    ]);
  }

  Widget _kartu(Map<String, dynamic> u) {
    final wa = '${u['wa'] ?? ''}';
    final deskripsi = '${u['deskripsi'] ?? ''}';
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 4, 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${u['nama']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 2),
              Text(
                [u['jenis'], u['kota'], u['provinsi']].where((e) => '${e ?? ''}'.isNotEmpty).join(' • '),
                style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
              ),
              if (deskripsi.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(deskripsi),
              ],
              if (wa.isNotEmpty) ...[
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: () => _wa(u),
                  icon: const Icon(Icons.chat, size: 18, color: Color(0xFF16A34A)),
                  label: const Text('WhatsApp'),
                  style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                ),
              ],
            ]),
          ),
          PopupMenuButton<String>(
            onSelected: (_) => _laporkan(u),
            itemBuilder: (_) => const [PopupMenuItem(value: 'lapor', child: Text('Laporkan'))],
          ),
        ]),
      ),
    );
  }
}
