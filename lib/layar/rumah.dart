import 'package:flutter/material.dart';

import 'beranda.dart';
import 'laporan.dart';
import 'riwayat.dart';

/// Kerangka utama: tiga tab di bawah.
class Rumah extends StatefulWidget {
  const Rumah({super.key});

  @override
  State<Rumah> createState() => _RumahState();
}

class _RumahState extends State<Rumah> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          Beranda(keRiwayat: () => setState(() => _tab = 1)),
          const Riwayat(),
          const Laporan(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Beranda'),
          NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Riwayat'),
          NavigationDestination(
              icon: Icon(Icons.insert_chart_outlined), selectedIcon: Icon(Icons.insert_chart), label: 'Laporan'),
        ],
      ),
    );
  }
}
