import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import 'cadangan.dart';
import 'db.dart';
import 'format.dart';
import 'pengaturan.dart';

/// Font bawaan PDF hanya mendukung huruf Latin dasar (emoji & simbol lain dibuang).
String _latin(String s) => String.fromCharCodes(s
    .replaceAll(' ', ' ')
    .replaceAll('–', '-')
    .replaceAll('—', '-')
    .runes
    .where((c) => c < 256));

String _rp(int n) => _latin(rupiah(n));

/// Laporan laba rugi satu periode (bulan / tahun) dalam PDF, lalu dibagikan.
Future<void> bagikanPdfLabaRugi(LabaRugi lr, String periode, {List<(DateTime, LabaRugi)>? perBulan}) async {
  final biru = PdfColor.fromInt(0xFF1D4ED8);
  final hijau = PdfColor.fromInt(0xFF16A34A);
  final merah = PdfColor.fromInt(0xFFDC2626);
  final abu = PdfColor.fromInt(0xFF6B7280);
  final usaha = Pengaturan.usaha.isEmpty ? 'Usaha Saya' : Pengaturan.usaha;

  pw.Widget baris(String kiri, int nilai,
          {bool tebal = false, bool kurang = false, PdfColor? warna, double indent = 0}) =>
      pw.Padding(
        padding: pw.EdgeInsets.only(left: indent, top: 3, bottom: 3),
        child: pw.Row(children: [
          pw.Expanded(
              child: pw.Text(_latin(kiri),
                  style: pw.TextStyle(fontSize: 10.5, fontWeight: tebal ? pw.FontWeight.bold : null))),
          pw.Text((kurang ? '(' : '') + _rp(nilai) + (kurang ? ')' : ''),
              style: pw.TextStyle(
                  fontSize: 10.5, color: warna, fontWeight: tebal ? pw.FontWeight.bold : null)),
        ]),
      );

  List<pw.Widget> grup(String judul, String kelompok, int total, {bool kurang = false}) => [
        pw.SizedBox(height: 8),
        pw.Text(_latin(judul), style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: biru)),
        for (final b in lr.kelompok(kelompok))
          baris(b.kategori.nama, b.kategori.jenis == Jenis.masuk ? b.total : -b.total,
              kurang: kurang, indent: 12),
        if (lr.kelompok(kelompok).isEmpty)
          pw.Padding(
              padding: const pw.EdgeInsets.only(left: 12, top: 3),
              child: pw.Text('-', style: pw.TextStyle(color: abu))),
        pw.Divider(color: abu, thickness: .4),
        baris('Total $judul', total, tebal: true, kurang: kurang),
      ];

  final doc = pw.Document(title: 'Laporan Laba Rugi $periode', author: usaha);
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(36),
    footer: (c) => pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
      pw.Text(_latin('Dibuat dengan aplikasi LabaKu • ${tglJam(DateTime.now())}'),
          style: pw.TextStyle(fontSize: 8, color: abu)),
      pw.Text('Hal ${c.pageNumber}/${c.pagesCount}', style: pw.TextStyle(fontSize: 8, color: abu)),
    ]),
    build: (c) => [
      pw.Text(_latin(usaha), style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
      pw.Text('LAPORAN LABA RUGI', style: pw.TextStyle(fontSize: 12, color: biru, letterSpacing: 1)),
      pw.Text(_latin('Periode: $periode'), style: pw.TextStyle(color: abu)),
      pw.SizedBox(height: 12),
      ...grup('Pendapatan usaha', Kelompok.pendapatan, lr.pendapatan),
      ...grup('Modal barang / bahan (HPP)', Kelompok.hpp, lr.hpp, kurang: true),
      pw.SizedBox(height: 4),
      baris('LABA KOTOR', lr.labaKotor, tebal: true, warna: lr.labaKotor >= 0 ? hijau : merah),
      ...grup('Biaya operasional', Kelompok.operasional, lr.operasional, kurang: true),
      pw.SizedBox(height: 6),
      pw.Container(
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(
            color: PdfColor.fromInt(lr.labaBersih >= 0 ? 0xFFDCFCE7 : 0xFFFEE2E2),
            borderRadius: pw.BorderRadius.circular(4)),
        child: baris(lr.labaBersih >= 0 ? 'LABA BERSIH' : 'RUGI BERSIH', lr.labaBersih,
            tebal: true, warna: lr.labaBersih >= 0 ? hijau : merah),
      ),
      if (lr.margin != null)
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 4),
          child: pw.Text('Margin laba bersih: ${lr.margin!.toStringAsFixed(1).replaceAll('.', ',')}%',
              style: pw.TextStyle(fontSize: 9, color: abu)),
        ),
      pw.SizedBox(height: 14),
      pw.Text('Di luar laba rugi', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: biru)),
      for (final b in lr.kelompok(Kelompok.nonLaba))
        baris('${b.kategori.nama} (${b.kategori.jenis == Jenis.masuk ? 'masuk' : 'keluar'})', b.total,
            indent: 12),
      if (lr.kelompok(Kelompok.nonLaba).isEmpty)
        pw.Padding(padding: const pw.EdgeInsets.only(left: 12, top: 3), child: pw.Text('-')),
      if (perBulan != null) ...[
        pw.SizedBox(height: 16),
        pw.Text('Rincian per bulan', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: biru)),
        pw.SizedBox(height: 4),
        pw.TableHelper.fromTextArray(
          headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
          cellStyle: const pw.TextStyle(fontSize: 9),
          cellAlignments: {
            0: pw.Alignment.centerLeft,
            1: pw.Alignment.centerRight,
            2: pw.Alignment.centerRight,
            3: pw.Alignment.centerRight
          },
          headers: ['Bulan', 'Pendapatan', 'HPP + Biaya', 'Laba bersih'],
          data: [
            for (final (b, x) in perBulan)
              [_latin(namaBulan(b)), _rp(x.pendapatan), _rp(x.hpp + x.operasional), _rp(x.labaBersih)]
          ],
        ),
      ],
    ],
  ));

  final aman = periode.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
  final f = await Cadangan.tulisSementara('laba-rugi-$aman.pdf', await doc.save());
  await Share.shareXFiles([XFile(f.path, mimeType: 'application/pdf')],
      text: 'Laporan laba rugi $usaha • $periode');
}

/// Laporan arus kas satu periode dalam PDF, lalu dibagikan.
Future<void> bagikanPdfArusKas(ArusKas ak, String periode) async {
  final biru = PdfColor.fromInt(0xFF1D4ED8);
  final hijau = PdfColor.fromInt(0xFF16A34A);
  final merah = PdfColor.fromInt(0xFFDC2626);
  final abu = PdfColor.fromInt(0xFF6B7280);
  final usaha = Pengaturan.usaha.isEmpty ? 'Usaha Saya' : Pengaturan.usaha;

  pw.Widget baris(String kiri, int nilai, {bool tebal = false, PdfColor? warna, double indent = 0}) => pw.Padding(
        padding: pw.EdgeInsets.only(left: indent, top: 3, bottom: 3),
        child: pw.Row(children: [
          pw.Expanded(
              child: pw.Text(_latin(kiri),
                  style: pw.TextStyle(fontSize: 10.5, fontWeight: tebal ? pw.FontWeight.bold : null))),
          pw.Text(_rp(nilai),
              style: pw.TextStyle(fontSize: 10.5, color: warna, fontWeight: tebal ? pw.FontWeight.bold : null)),
        ]),
      );

  pw.Widget judul(String t) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 10, bottom: 2),
        child: pw.Text(_latin(t), style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: biru)),
      );

  final nonLaba = ak.lr.kelompok(Kelompok.nonLaba);
  final doc = pw.Document(title: 'Laporan Arus Kas $periode', author: usaha);
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(36),
    footer: (c) => pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
      pw.Text(_latin('Dibuat dengan aplikasi LabaKu • ${tglJam(DateTime.now())}'),
          style: pw.TextStyle(fontSize: 8, color: abu)),
      pw.Text('Hal ${c.pageNumber}/${c.pagesCount}', style: pw.TextStyle(fontSize: 8, color: abu)),
    ]),
    build: (c) => [
      pw.Text(_latin(usaha), style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
      pw.Text('LAPORAN ARUS KAS', style: pw.TextStyle(fontSize: 12, color: biru, letterSpacing: 1)),
      pw.Text(_latin('Periode: $periode'), style: pw.TextStyle(color: abu)),
      pw.SizedBox(height: 8),
      baris('SALDO KAS AWAL', ak.awal, tebal: true),
      judul('Arus kas dari kegiatan usaha'),
      baris('Penerimaan dari usaha', ak.penerimaanUsaha, indent: 12),
      baris('Pembayaran modal barang & biaya', -ak.pembayaranUsaha, indent: 12),
      pw.Divider(color: abu, thickness: .4),
      baris('Arus kas bersih dari usaha', ak.arusUsaha, tebal: true, warna: ak.arusUsaha >= 0 ? hijau : merah),
      judul('Arus kas modal, pinjaman & pribadi'),
      for (final b in nonLaba)
        baris(b.kategori.nama, b.kategori.jenis == Jenis.masuk ? b.total : -b.total, indent: 12),
      if (nonLaba.isEmpty)
        pw.Padding(padding: const pw.EdgeInsets.only(left: 12, top: 3), child: pw.Text('-', style: pw.TextStyle(color: abu))),
      pw.Divider(color: abu, thickness: .4),
      baris('Arus kas bersih modal & pribadi', ak.arusNonLaba, tebal: true),
      pw.SizedBox(height: 6),
      baris('KENAIKAN (PENURUNAN) KAS', ak.perubahan, tebal: true, warna: ak.perubahan >= 0 ? hijau : merah),
      pw.Container(
        margin: const pw.EdgeInsets.only(top: 6),
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(color: PdfColor.fromInt(0xFFDBEAFE), borderRadius: pw.BorderRadius.circular(4)),
        child: baris('SALDO KAS AKHIR', ak.akhir, tebal: true, warna: biru),
      ),
      pw.SizedBox(height: 16),
      pw.Text('Rincian per dompet', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: biru)),
      pw.SizedBox(height: 4),
      pw.TableHelper.fromTextArray(
        headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
        cellStyle: const pw.TextStyle(fontSize: 9),
        cellAlignments: {
          0: pw.Alignment.centerLeft,
          for (var i = 1; i <= 5; i++) i: pw.Alignment.centerRight,
        },
        headers: ['Dompet', 'Saldo awal', 'Masuk', 'Keluar', 'Pindah (+/-)', 'Saldo akhir'],
        data: [
          for (final d in ak.dompet)
            [
              _latin(d.dompet.nama),
              _rp(d.awal),
              _rp(d.masuk),
              _rp(d.keluar),
              _rp(d.pindahMasuk - d.pindahKeluar),
              _rp(d.akhir),
            ],
        ],
      ),
      pw.SizedBox(height: 6),
      pw.Text(_latin('Pindah dana antar dompet (mis. setor tunai ke bank) tidak mengubah total kas.'),
          style: pw.TextStyle(fontSize: 8.5, color: abu)),
    ],
  ));

  final aman = periode.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
  final f = await Cadangan.tulisSementara('arus-kas-$aman.pdf', await doc.save());
  await Share.shareXFiles([XFile(f.path, mimeType: 'application/pdf')], text: 'Laporan arus kas $usaha • $periode');
}
