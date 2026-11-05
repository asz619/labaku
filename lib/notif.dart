import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'pengaturan.dart';

/// Pengingat harian untuk mencatat keuangan (gratis untuk semua pengguna).
class Notif {
  static final _p = FlutterLocalNotificationsPlugin();
  static bool _siap = false;

  static Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      final jam = DateTime.now().timeZoneOffset.inHours;
      tz.setLocalLocation(tz.getLocation(
          jam >= 9 ? 'Asia/Jayapura' : (jam == 8 ? 'Asia/Makassar' : 'Asia/Jakarta')));
      await _p.initialize(
          const InitializationSettings(android: AndroidInitializationSettings('ic_notif')));
      _siap = true;
    } catch (_) {
      _siap = false;
    }
  }

  static Future<bool> mintaIzin() async {
    final a = _p.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await a?.requestNotificationsPermission() ?? false;
  }

  static const _detail = NotificationDetails(
    android: AndroidNotificationDetails('harian', 'Pengingat harian',
        channelDescription: 'Mengingatkan untuk mencatat pemasukan & pengeluaran hari ini',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority),
  );

  static Future<void> jadwalkan() async {
    if (!_siap) return;
    try {
      await _p.cancelAll();
      if (!Pengaturan.pengingat) return;
      final s = tz.TZDateTime.now(tz.local);
      var w = tz.TZDateTime(tz.local, s.year, s.month, s.day, Pengaturan.jamPengingat);
      if (w.isBefore(s)) w = w.add(const Duration(days: 1));
      await _p.zonedSchedule(
        1,
        'Sudah catat keuangan hari ini?',
        'Catat penjualan & pengeluaran sekarang, cuma beberapa detik 📒',
        w,
        _detail,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {
      // Pengingat bersifat tambahan; kegagalan tidak boleh mengganggu pencatatan.
    }
  }
}
