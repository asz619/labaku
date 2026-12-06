import 'package:flutter/material.dart';

import '../db.dart';
import '../format.dart';
import '../tema.dart';
import '../sinkron.dart';
import 'kategori_layar.dart';
import 'komponen.dart';

/// Catat / ubah satu transaksi: uang masuk, uang keluar, atau pindah dana antar dompet.
class FormTransaksi extends StatefulWidget {
  final String jenis;
  final Transaksi? ubah;
  const FormTransaksi({super.key, this.jenis = Jenis.masuk, this.ubah});

  static Future<void> buka(BuildContext context, {String jenis = Jenis.masuk, Transaksi? ubah}) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => FormTransaksi(jenis: jenis, ubah: ubah)));

  @override
  State<FormTransaksi> createState() => _FormTransaksiState();
}

class _FormTransaksiState extends State<FormTransaksi> {
  late String _jenis;
  final _jumlah = TextEditingController();
  final _catatan = TextEditingController();
  int? _kategori;
  int? _dompet;
  int? _tujuan;
  late DateTime _tanggal;
  bool _simpan = false;

  bool get _baru => widget.ubah == null;

  @override
  void initState() {
    super.initState();
    final t = widget.ubah;
    _jenis = t?.jenis ?? widget.jenis;
    _tanggal = t?.tanggal ?? DateTime.now();
    if (t != null) {
      _jumlah.text = ribuan(t.jumlah);
      _catatan.text = t.catatan;
      _kategori = t.kategoriId;
      _dompet = t.dompetId;
      _tujuan = t.dompetTujuanId;
    }
    final aktif = Db.dompetAktif;
    _dompet ??= aktif.isEmpty ? null : aktif.first.id;
    _pilihKategoriAwal();
  }

  void _pilihKategoriAwal() {
    final daftar = Db.kategoriJenis(_jenis);
    if (_kategori == null || Db.kategori[_kategori]?.jenis != _jenis) {
      _kategori = daftar.isEmpty ? null : daftar.first.id;
    }
  }

  void _gantiJenis(String j) {
    setState(() {
      _jenis = j;
      _pilihKategoriAwal();
      if (j == Jenis.pindah && _tujuan == null) {
        final lain = Db.dompetAktif.where((d) => d.id != _dompet);
        _tujuan = lain.isEmpty ? null : lain.first.id;
      }
    });
  }

  Future<void> _pilihTanggal() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (d == null) return;
    setState(() => _tanggal = DateTime(d.year, d.month, d.day, _tanggal.hour, _tanggal.minute));
  }

  String? _cek() {
    if (angka(_jumlah.text) <= 0) return 'Isi jumlah uang dulu';
    if (_dompet == null) return 'Pilih dompet';
    if (_jenis == Jenis.pindah) {
      if (_tujuan == null) return 'Pilih dompet tujuan (tambah dompet dulu bila baru punya satu)';
      if (_tujuan == _dompet) return 'Dompet asal dan tujuan tidak boleh sama';
    } else if (_kategori == null) {
      return 'Pilih kategori';
    }
    return null;
  }

  Future<void> _simpanData() async {
    final galat = _cek();
    if (galat != null) {
      pesan(context, galat);
      return;
    }
    setState(() => _simpan = true);
    await Db.simpanTransaksi(Transaksi(
      id: widget.ubah?.id,
      tanggal: _tanggal,
      jenis: _jenis,
      jumlah: angka(_jumlah.text),
      kategoriId: _kategori,
      dompetId: _dompet!,
      dompetTujuanId: _tujuan,
      catatan: _catatan.text,
    ));
    if (!mounted) return;
    Navigator.pop(context);
    pesan(context, _baru ? 'Tersimpan ✔' : 'Perubahan disimpan');
  }

  Future<void> _hapus() async {
    if (!await konfirmasi(context, 'Hapus transaksi?', 'Catatan ini akan dihapus permanen.',
        ya: 'Hapus', bahaya: true)) {
      return;
    }
    await Db.hapusTransaksi(widget.ubah!.id!);
    if (mounted) Navigator.pop(context);
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.bold)),
      );

  Widget _pilihDompet(int? nilai, ValueChanged<int> ubah, {int? kecuali}) {
    final daftar = Db.dompetAktif.where((d) => d.id != kecuali).toList();
    // Dompet lama yang sudah diarsipkan tetap ditampilkan saat mengubah transaksi lama.
    if (nilai != null && !daftar.any((d) => d.id == nilai) && Db.dompet[nilai] != null) {
      daftar.add(Db.dompet[nilai]!);
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final d in daftar)
          ChoiceChip(
            label: Text(d.nama),
            selected: nilai == d.id,
            onSelected: (_) => ubah(d.id!),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final warna = switch (_jenis) {
      Jenis.masuk => warnaMasuk,
      Jenis.keluar => warnaKeluar,
      _ => warnaPindah,
    };
    final kategori = Db.kategoriJenis(_jenis);
    if (_kategori != null && !kategori.any((k) => k.id == _kategori) && Db.kategori[_kategori] != null) {
      kategori.add(Db.kategori[_kategori]!);
    }
    final banyakDompet = Db.dompetAktif.length > 1;

    return Scaffold(
      appBar: AppBar(
        title: Text(_baru ? 'Catat transaksi' : 'Ubah transaksi'),
        actions: [
          if (!_baru) IconButton(tooltip: 'Hapus', onPressed: _hapus, icon: const Icon(Icons.delete_outline)),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SegmentedButton<String>(
                  segments: [
                    const ButtonSegment(value: Jenis.masuk, label: Text('Masuk'), icon: Icon(Icons.south_west)),
                    const ButtonSegment(value: Jenis.keluar, label: Text('Keluar'), icon: Icon(Icons.north_east)),
                    if (banyakDompet || _jenis == Jenis.pindah)
                      const ButtonSegment(value: Jenis.pindah, label: Text('Pindah'), icon: Icon(Icons.swap_horiz)),
                  ],
                  selected: {_jenis},
                  onSelectionChanged: (s) => _gantiJenis(s.first),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _jumlah,
                  autofocus: _baru,
                  keyboardType: TextInputType.number,
                  inputFormatters: [RibuanFormatter()],
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: warna),
                  decoration: InputDecoration(
                    labelText: 'Jumlah',
                    prefixText: 'Rp ',
                    prefixStyle: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: warna),
                  ),
                ),
                if (_jenis != Jenis.pindah) ...[
                  _label('Kategori'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final k in kategori)
                        ChoiceChip(
                          avatar: Text(k.emoji),
                          label: Text(k.nama),
                          selected: _kategori == k.id,
                          onSelected: (_) => setState(() => _kategori = k.id),
                        ),
                      if (!Sinkron.kasir)
                      ActionChip(
                        avatar: const Icon(Icons.edit, size: 18),
                        label: const Text('Atur'),
                        onPressed: () async {
                          await Navigator.push(
                              context, MaterialPageRoute(builder: (_) => KategoriLayar(jenis: _jenis)));
                          if (mounted) setState(_pilihKategoriAwal);
                        },
                      ),
                    ],
                  ),
                  if (_kategori != null && Db.kategori[_kategori]?.kelompok == Kelompok.nonLaba)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'ℹ️ Kategori ini tidak dihitung sebagai laba/rugi, tapi tetap mengubah saldo.',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                      ),
                    ),
                ],
                if (banyakDompet || _jenis == Jenis.pindah) ...[
                  _label(_jenis == Jenis.pindah ? 'Dari dompet' : 'Dompet'),
                  _pilihDompet(_dompet, (v) => setState(() => _dompet = v)),
                ],
                if (_jenis == Jenis.pindah) ...[
                  _label('Ke dompet'),
                  _pilihDompet(_tujuan, (v) => setState(() => _tujuan = v), kecuali: _dompet),
                ],
                _label('Tanggal'),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                      alignment: Alignment.centerLeft, minimumSize: const Size.fromHeight(48)),
                  onPressed: _pilihTanggal,
                  icon: const Icon(Icons.calendar_today, size: 18),
                  label: Text(labelHari(_tanggal)),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _catatan,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 2,
                  minLines: 1,
                  decoration: const InputDecoration(
                      labelText: 'Catatan (boleh kosong)', hintText: 'mis. 20 bungkus nasi, Pak Budi'),
                ),
              ],
            ),
          ),
          TombolBawah(label: 'Simpan', warna: warna, onPressed: _simpan ? null : _simpanData),
        ],
      ),
    );
  }
}
