import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../pro.dart';
import '../tema.dart';

class ProLayar extends StatefulWidget {
  final String? alasan;
  const ProLayar({super.key, this.alasan});

  static Future<void> tawarkan(BuildContext context, {String? alasan}) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => ProLayar(alasan: alasan)));

  @override
  State<ProLayar> createState() => _ProLayarState();
}

class _ProLayarState extends State<ProLayar> {
  @override
  void initState() {
    super.initState();
    Pro.i.addListener(_segarkan);
    // Harga gagal dimuat saat aplikasi dibuka? Coba lagi begitu halaman ini tampil.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !Pro.i.memuat && Pro.i.produk.isEmpty) Pro.i.muatProduk();
    });
  }

  @override
  void dispose() {
    Pro.i.removeListener(_segarkan);
    super.dispose();
  }

  void _segarkan() {
    if (mounted) setState(() {});
  }

  static const _manfaat = [
    (Icons.calendar_month, 'Laporan tahunan', 'Laba rugi setahun penuh + rincian tiap bulan'),
    (Icons.bar_chart, 'Grafik tren laba', 'Lihat bulan mana yang paling untung & paling boros'),
    (Icons.picture_as_pdf, 'Laporan PDF', 'Rapi untuk pengajuan KUR, koperasi, atau laporan ke mitra'),
    (Icons.table_view, 'Ekspor Excel (CSV)', 'Semua transaksi untuk dibuka di Excel / Google Sheets'),
    (Icons.account_balance_wallet, 'Dompet tanpa batas', 'Gratis: ${Pro.batasDompet} dompet. Pro: kas, bank, e-wallet, QRIS…'),
    (Icons.category, 'Kategori sendiri', 'Buat kategori per menu / produk / jenis biaya'),
  ];

  Future<void> _kode() async {
    final c = TextEditingController();
    final kode = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Kode akses'),
        content: TextField(
          controller: c,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(hintText: 'Masukkan kode'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(d, c.text), child: const Text('Pakai')),
        ],
      ),
    );
    if (kode == null || !mounted) return;
    if (!Pro.i.pakaiKode(kode)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kode tidak berlaku.')));
    }
  }

  String _label(ProductDetails d) =>
      d.id == Pro.idTahunan ? 'Tahunan — ${d.price}/tahun' : 'Bulanan — ${d.price}/bulan';

  @override
  Widget build(BuildContext context) {
    final pro = Pro.i;
    return Scaffold(
      appBar: AppBar(title: const Text('LabaKu Pro')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.paddingOf(context).bottom),
        children: [
          if (widget.alasan != null && !pro.aktif)
            Card(
              color: Colors.amber.shade50,
              child: Padding(padding: const EdgeInsets.all(12), child: Text(widget.alasan!)),
            ),
          const SizedBox(height: 8),
          const Text('Tahu persis untung usaha Anda, tiap bulan & tiap tahun.',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text('±Rp500 per hari — lebih murah dari segelas es teh.'),
          const SizedBox(height: 12),
          for (final m in _manfaat)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(m.$1, color: warnaUtama),
              title: Text(m.$2),
              subtitle: Text(m.$3),
            ),
          const SizedBox(height: 8),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                '🔒 Janji kami: data Anda tidak pernah dikunci. Bila langganan berhenti, semua '
                'catatan tetap bisa dilihat, ditambah, dan dicadangkan. Mencatat & laporan bulanan '
                'selamanya gratis.',
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (pro.langganan)
            const ListTile(
              leading: Icon(Icons.verified, color: warnaMasuk),
              title: Text('LabaKu Pro aktif'),
              subtitle: Text('Terima kasih sudah mendukung LabaKu!'),
            )
          else ...[
            if (pro.masaCoba)
              ListTile(
                leading: const Icon(Icons.hourglass_bottom, color: Colors.orange),
                title: Text('Masa coba: sisa ${pro.sisaHariCoba} hari'),
                subtitle: const Text('Berlangganan agar fitur Pro tetap aktif setelah masa coba.'),
              )
            else if (pro.bisaCoba)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  onPressed: pro.mulaiCoba,
                  icon: const Icon(Icons.card_giftcard),
                  label: Text('Coba gratis ${Pro.hariCoba} hari (tanpa bayar)'),
                ),
              ),
            if (pro.memuat)
              const Center(child: CircularProgressIndicator())
            else if (!pro.tersedia || pro.produk.isEmpty) ...[
              const Text(
                'Langganan belum bisa dimuat. Pastikan aplikasi dipasang dari Google Play '
                'dan HP tersambung internet, lalu coba lagi.',
              ),
              if (pro.alasanGagal != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('Sebab: ${pro.alasanGagal}',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                onPressed: pro.muatProduk,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
              ),
            ] else
              for (final d in pro.produk)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    onPressed: () => pro.beli(d),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_label(d),
                              textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
                          if (d.id == Pro.idTahunan)
                            const Text('Hemat ±30%',
                                textAlign: TextAlign.center, style: TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                ),
          ],
          if (pro.pesan != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(pro.pesan!, style: TextStyle(color: Colors.grey.shade700)),
            ),
          TextButton(onPressed: pro.pulihkan, child: const Text('Sudah berlangganan? Pulihkan')),
          if (!pro.langganan) TextButton(onPressed: _kode, child: const Text('Punya kode akses?')),
          const Text(
            'Langganan diperpanjang otomatis lewat Google Play dan bisa dibatalkan kapan saja '
            'di Play Store › Profil › Pembayaran & langganan.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}
