import 'package:flutter/material.dart';

/// Tombol besar di bawah layar. Diletakkan di dalam body (bukan bottomNavigationBar)
/// supaya naik bersama keyboard dan tidak tertutup tombol navigasi HP.
class TombolBawah extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final Color? warna;
  final IconData? ikon;
  const TombolBawah({super.key, required this.label, this.onPressed, this.warna, this.ikon});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            backgroundColor: warna,
          ),
          onPressed: onPressed,
          icon: Icon(ikon ?? Icons.check),
          label: Text(label, style: const TextStyle(fontSize: 16)),
        ),
      ),
    );
  }
}

Future<bool> konfirmasi(BuildContext context, String judul, String isi,
    {String ya = 'Ya', bool bahaya = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(judul),
      content: Text(isi),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
        FilledButton(
          style: bahaya ? FilledButton.styleFrom(backgroundColor: Colors.red) : null,
          onPressed: () => Navigator.pop(c, true),
          child: Text(ya),
        ),
      ],
    ),
  );
  return r ?? false;
}

void pesan(BuildContext context, String teks, {SnackBarAction? aksi}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(teks), action: aksi));
}
