import 'package:flutter/material.dart';

import '../sinkron.dart';
import 'beranda.dart';
import 'laporan.dart';
import 'riwayat.dart';

/// Kerangka utama: tab di bawah. HP kasir tidak punya tab Laporan.
class Rumah extends StatefulWidget {
  const Rumah({super.key});

  @override
  State<Rumah> createState() => _RumahState();
}

class _RumahState extends State<Rumah> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: Sinkron.peranBerubah,
      builder: (c, _, __) {
        final kasir = Sinkron.kasir;
        final tab = kasir && _tab > 1 ? 0 : _tab;
        return Scaffold(
          body: IndexedStack(
            index: tab,
            children: [
              Beranda(keRiwayat: () => setState(() => _tab = 1)),
              const Riwayat(),
              if (!kasir) const Laporan(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: [
              const NavigationDestination(
                  icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Beranda'),
              const NavigationDestination(
                  icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Riwayat'),
              if (!kasir)
                const NavigationDestination(
                    icon: Icon(Icons.insert_chart_outlined), selectedIcon: Icon(Icons.insert_chart), label: 'Laporan'),
            ],
          ),
        );
      },
    );
  }
}
