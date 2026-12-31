import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../cadangan.dart';
import '../format.dart';
import '../notif.dart';
import '../pengaturan.dart';
import '../pro.dart';
import 'dompet_layar.dart';
import 'kategori_layar.dart';
import 'komponen.dart';
import 'kunci_pin.dart';
import 'pro_layar.dart';
import 'profil_usaha_layar.dart';
import '../web.dart';
import '../sinkron.dart';
import 'sinkron_layar.dart';

/// Isi setelah halaman Google Sites kebijakan privasi LabaKu dibuat.
const kebijakanPrivasi = 'https://gembalausaha.online/labaku/privasi.html';

class PengaturanLayar extends StatefulWidget {
  const PengaturanLayar({super.key});

  @override
  State<PengaturanLayar> createState() => _PengaturanLayarState();
}

class _PengaturanLayarState extends State<PengaturanLayar> {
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

  Future<void> _namaUsaha() async {
    final c = TextEditingController(text: Pengaturan.usaha);
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Nama usaha'),
        content: TextField(controller: c, autofocus: true, textCapitalization: TextCapitalization.words),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok == true) {
      setState(() => Pengaturan.usaha = c.text);
      Web.kirimUsaha();
      Sinkron.gantiNamaUsaha();
    }
  }

  Future<void> _pin(bool aktif) async {
    if (aktif) {
      final p = await KunciPin.buat(context);
      if (p != null) setState(() => Pengaturan.pin = p);
    } else {
      setState(() => Pengaturan.pin = '');
    }
  }

  Future<void> _pengingat(bool v) async {
    if (v) await Notif.mintaIzin();
    setState(() => Pengaturan.pengingat = v);
    await Notif.jadwalkan();
  }

  Future<void> _jam() async {
    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: Pengaturan.jamPengingat, minute: 0));
    if (t == null) return;
    setState(() => Pengaturan.jamPengingat = t.hour);
    await Notif.jadwalkan();
  }

  Future<void> _pulihkan() async {
    if (Sinkron.aktif) {
      pesan(context, 'Usaha ini dipakai di banyak HP. Keluar dari usaha bersama dulu sebelum memulihkan cadangan.');
      return;
    }
    try {
      final m = await Cadangan.pilihFile();
      if (m == null || !mounted) return;
      final ok = await konfirmasi(context, 'Pulihkan data?',
          'Semua data di HP ini akan DIGANTI dengan isi cadangan (${m['dibuat'] ?? ''}).',
          ya: 'Pulihkan', bahaya: true);
      if (!ok) return;
      await Cadangan.pulihkan(m);
      if (mounted) pesan(context, 'Data berhasil dipulihkan');
    } catch (e) {
      if (mounted) pesan(context, 'Gagal: $e');
    }
  }

  Widget _judul(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
        child: Text(t, style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold)),
      );

  @override
  Widget build(BuildContext context) {
    final b = Pengaturan.backupTerakhir;
    final pro = Pro.i;
    final kasir = Sinkron.kasir;
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          if (!kasir)
          ListTile(
            leading: const Icon(Icons.workspace_premium, color: Colors.amber),
            title: Text(pro.langganan
                ? 'LabaKu Pro aktif'
                : pro.masaCoba
                    ? 'Masa coba Pro: sisa ${pro.sisaHariCoba} hari'
                    : 'LabaKu Pro'),
            subtitle: const Text('Laporan tahunan, grafik, PDF, Excel, dompet & kategori tanpa batas'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => ProLayar.tawarkan(context),
          ),
          _judul('Usaha'),
          ListTile(
            leading: const Icon(Icons.devices),
            title: const Text('Pakai di banyak HP'),
            subtitle: Text(Sinkron.aktif
                ? 'Tersambung sebagai ${kasir ? 'kasir' : 'pemilik'}'
                : 'Pemilik & kasir mencatat di HP masing-masing'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const SinkronLayar()));
              if (mounted) setState(() {});
            },
          ),
          if (!kasir) ...[
          ListTile(
            leading: const Icon(Icons.storefront),
            title: const Text('Nama usaha'),
            subtitle: Text(Pengaturan.usaha.isEmpty ? '(belum diisi)' : Pengaturan.usaha),
            onTap: _namaUsaha,
          ),
          ListTile(
            leading: const Icon(Icons.account_balance_wallet_outlined),
            title: const Text('Dompet & rekening'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DompetLayar())),
          ),
          ListTile(
            leading: const Icon(Icons.category_outlined),
            title: const Text('Kategori'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const KategoriLayar())),
          ),
          ],
          _judul('Keamanan & pengingat'),
          SwitchListTile(
            secondary: const Icon(Icons.lock_outline),
            title: const Text('Kunci dengan PIN'),
            subtitle: const Text('Diminta setiap aplikasi dibuka'),
            value: Pengaturan.pin.isNotEmpty,
            onChanged: _pin,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_outlined),
            title: const Text('Pengingat harian'),
            subtitle: Text('Ingatkan mencatat setiap pukul ${Pengaturan.jamPengingat.toString().padLeft(2, '0')}.00'),
            value: Pengaturan.pengingat,
            onChanged: _pengingat,
          ),
          if (Pengaturan.pengingat)
            ListTile(
              leading: const SizedBox(),
              title: const Text('Ubah jam pengingat'),
              onTap: _jam,
            ),
          _judul('Kutipan & gembalausaha.online'),
          SwitchListTile(
            secondary: const Icon(Icons.format_quote),
            title: const Text('Kutipan harian di beranda'),
            subtitle: const Text('Kutipan usaha, menabung & keuangan, berganti setiap hari'),
            value: Pengaturan.tampilKutipan,
            onChanged: (v) => setState(() => Pengaturan.tampilKutipan = v),
          ),
          if (!kasir)
            ListTile(
              leading: const Icon(Icons.public),
              title: const Text('Profil usaha & Info LabaKu'),
              subtitle: Text(!Pengaturan.daftarUsaha
                  ? 'Belum terdaftar — tampilkan usaha Anda ke pengguna LabaKu lain'
                  : Pengaturan.tampilInfo
                      ? 'Tampil di Info LabaKu${Pengaturan.kota.isEmpty ? '' : ' • ${Pengaturan.kota}'}'
                      : 'Terdaftar (hanya statistik, kartu tidak ditampilkan)'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await ProfilUsahaLayar.buka(context);
                if (mounted) setState(() {});
              },
            ),
          if (!kasir) ...[
          _judul('Cadangan data'),
          ListTile(
            leading: const Icon(Icons.backup_outlined),
            title: const Text('Cadangkan sekarang'),
            subtitle: Text(b == null
                ? 'Belum pernah. Simpan ke WhatsApp sendiri / Google Drive / email.'
                : 'Terakhir: ${tglJam(b)}'),
            onTap: () async {
              await Cadangan.ekspor();
              if (mounted) setState(() {});
            },
          ),
          ListTile(
            leading: const Icon(Icons.restore),
            title: const Text('Pulihkan dari file cadangan'),
            subtitle: const Text('Untuk pindah HP atau setelah pasang ulang'),
            onTap: _pulihkan,
          ),
          ],
          _judul('Lainnya'),
          ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: const Text('Catat utang pelanggan?'),
            subtitle: const Text('Coba BonBeres — buku bon & tagih lewat WhatsApp'),
            onTap: () => launchUrl(Uri.parse('https://play.google.com/store/apps/details?id=id.bonku.app'),
                mode: LaunchMode.externalApplication),
          ),
          if (kebijakanPrivasi.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: const Text('Kebijakan privasi'),
              onTap: () => launchUrl(Uri.parse(kebijakanPrivasi), mode: LaunchMode.externalApplication),
            ),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('LabaKu'),
            subtitle: Text('Tanpa akun, tanpa iklan. Catatan tersimpan di HP; '
                'di server hanya bila memakai "Pakai di banyak HP".'),
          ),
        ],
      ),
    );
  }
}
