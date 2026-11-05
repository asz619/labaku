import 'package:flutter/material.dart';

import '../pengaturan.dart';
import '../tema.dart';
import 'rumah.dart';

/// Layar PIN 4 angka. Mode buka (saat aplikasi dibuka) atau mode buat PIN baru.
class KunciPin extends StatefulWidget {
  final bool buatBaru;
  const KunciPin({super.key, this.buatBaru = false});

  /// Minta PIN baru dua kali. Mengembalikan PIN atau null bila dibatalkan.
  static Future<String?> buat(BuildContext context) => Navigator.push<String>(
      context, MaterialPageRoute(builder: (_) => const KunciPin(buatBaru: true)));

  @override
  State<KunciPin> createState() => _KunciPinState();
}

class _KunciPinState extends State<KunciPin> {
  String _isi = '';
  String? _pertama;
  String? _galat;

  String get _judul {
    if (!widget.buatBaru) return 'Masukkan PIN';
    return _pertama == null ? 'Buat PIN 4 angka' : 'Ulangi PIN';
  }

  void _tekan(String a) {
    if (_isi.length >= 4) return;
    setState(() {
      _isi += a;
      _galat = null;
    });
    if (_isi.length == 4) Future.delayed(const Duration(milliseconds: 120), _cek);
  }

  void _cek() {
    if (!mounted) return;
    if (!widget.buatBaru) {
      if (_isi == Pengaturan.pin) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const Rumah()));
      } else {
        setState(() {
          _isi = '';
          _galat = 'PIN salah';
        });
      }
      return;
    }
    if (_pertama == null) {
      setState(() {
        _pertama = _isi;
        _isi = '';
      });
    } else if (_pertama == _isi) {
      Navigator.pop(context, _isi);
    } else {
      setState(() {
        _pertama = null;
        _isi = '';
        _galat = 'PIN tidak sama, ulangi dari awal';
      });
    }
  }

  Widget _tombol(String a) => Padding(
        padding: const EdgeInsets.all(8),
        child: SizedBox(
          width: 72,
          height: 72,
          child: a.isEmpty
              ? null
              : FilledButton.tonal(
                  style: FilledButton.styleFrom(shape: const CircleBorder()),
                  onPressed: () {
                    if (a == '⌫') {
                      if (_isi.isNotEmpty) setState(() => _isi = _isi.substring(0, _isi.length - 1));
                    } else {
                      _tekan(a);
                    }
                  },
                  child: Text(a, style: const TextStyle(fontSize: 24)),
                ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    const baris = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['', '0', '⌫'],
    ];
    return Scaffold(
      appBar: widget.buatBaru ? AppBar() : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock, size: 48, color: warnaUtama),
                const SizedBox(height: 12),
                Text(_judul, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(
                    4,
                    (i) => Container(
                      margin: const EdgeInsets.all(8),
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i < _isi.length ? warnaUtama : Colors.grey.shade300,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 24,
                  child: _galat == null ? null : Text(_galat!, style: const TextStyle(color: Colors.red)),
                ),
                for (final b in baris) Row(mainAxisSize: MainAxisSize.min, children: b.map(_tombol).toList()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
