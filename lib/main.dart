import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'db.dart';
import 'layar/kunci_pin.dart';
import 'layar/mulai.dart';
import 'layar/rumah.dart';
import 'notif.dart';
import 'pengaturan.dart';
import 'pro.dart';
import 'sinkron.dart';
import 'tema.dart';
import 'web.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  await Pengaturan.muat();
  await Db.init();
  runApp(const LabaKuApp());

  // Setelah tampilan muncul: cek langganan & jadwalkan pengingat.
  await Notif.init();
  await Notif.jadwalkan();
  // Kutipan harian & daftar usaha: saat dibuka dan tiap kali aplikasi kembali aktif.
  _siklus = AppLifecycleListener(onResume: () {
    Web.segarkan();
    Sinkron.jalankan();
  });
  // Tidak ditunggu: internet lambat tidak boleh menunda pemeriksaan langganan.
  Web.segarkan();
  Sinkron.init();
  Sinkron.jalankan();
  await Pro.i.init();
}

// ignore: unused_element
late final AppLifecycleListener _siklus;

class LabaKuApp extends StatelessWidget {
  const LabaKuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LabaKu',
      debugShowCheckedModeBanner: false,
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: warnaUtama),
        inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
      ),
      home: !Pengaturan.sudahMulai
          ? const Mulai()
          : (Pengaturan.pin.isEmpty ? const Rumah() : const KunciPin()),
    );
  }
}
