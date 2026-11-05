import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

final _rp = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);
final _ribuan = NumberFormat.decimalPattern('id_ID');

String rupiah(int n) => _rp.format(n);
String ribuan(int n) => _ribuan.format(n);

/// Rupiah ringkas untuk grafik: 1,2 jt / 850 rb.
String rupiahPendek(int n) {
  final a = n.abs();
  String t;
  if (a >= 1000000000) {
    t = '${(a / 1000000000).toStringAsFixed(1)} M';
  } else if (a >= 1000000) {
    t = '${(a / 1000000).toStringAsFixed(1)} jt';
  } else if (a >= 1000) {
    t = '${(a / 1000).round()} rb';
  } else {
    t = '$a';
  }
  t = t.replaceAll('.0 ', ' ').replaceAll('.', ',');
  return (n < 0 ? '-' : '') + t;
}

String tgl(DateTime d) => DateFormat('d MMM yyyy', 'id_ID').format(d);
String tglHari(DateTime d) => DateFormat('EEEE, d MMM yyyy', 'id_ID').format(d);
String tglJam(DateTime d) => DateFormat('d MMM yyyy, HH:mm', 'id_ID').format(d);
String namaBulan(DateTime d) => DateFormat('MMMM yyyy', 'id_ID').format(d);
String bulanPendek(DateTime d) => DateFormat('MMM', 'id_ID').format(d);
String kunciHari(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

DateTime hariIni() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

String labelHari(DateTime d) {
  final h = hariIni().difference(DateTime(d.year, d.month, d.day)).inDays;
  if (h == 0) return 'Hari ini';
  if (h == 1) return 'Kemarin';
  return tglHari(d);
}

int angka(String s) => int.tryParse(s.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

/// Format angka ribuan saat mengetik: 150000 -> 150.000
class RibuanFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue(text: '');
    if (digits.length > 12) digits = digits.substring(0, 12);
    final t = ribuan(int.parse(digits));
    return TextEditingValue(text: t, selection: TextSelection.collapsed(offset: t.length));
  }
}
