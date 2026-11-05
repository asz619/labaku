import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../pro.dart';
import '../tema.dart';
import '../web.dart';

/// Kutipan usaha / menabung / keuangan yang berganti setiap hari.
class KartuKutipan extends StatelessWidget {
  const KartuKutipan({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<(String, String)>(
      valueListenable: Web.kutipan,
      builder: (c, k, _) => Card(
        margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        elevation: 0,
        color: warnaUtama.withValues(alpha: .07),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('💡 Kutipan hari ini',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade700)),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Text('“${k.$1}”',
                    style: const TextStyle(fontSize: 15, fontStyle: FontStyle.italic, height: 1.4)),
              ),
              Row(children: [
                Expanded(
                  child: k.$2.isEmpty
                      ? const SizedBox.shrink()
                      : Text('— ${k.$2}', style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                ),
                IconButton(
                  tooltip: 'Bagikan',
                  icon: const Icon(Icons.share, size: 20),
                  // Versi gratis menyertakan nama aplikasi (promosi dari mulut ke mulut).
                  onPressed: () => Share.share('“${k.$1}”${k.$2.isEmpty ? '' : '\n— ${k.$2}'}'
                      '${Pro.i.aktif ? '' : '\n\nKutipan harian dari aplikasi LabaKu 📒'}'),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
