import 'dart:math';
import 'package:flutter/services.dart';

const List<String> kBulan = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
];

String _two(int n) => n.toString().padLeft(2, '0');

String thousands(String digits) {
  final b = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) b.write('.');
    b.write(digits[i]);
  }
  return b.toString();
}

String rupiah(num v, {bool plus = false}) {
  final neg = v < 0;
  final body = thousands(v.abs().round().toString());
  return '${neg ? '-' : (plus ? '+' : '')}Rp $body';
}

double parseNominal(String s) =>
    double.tryParse(s.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

String monthLabel(String key) {
  final p = key.split('-');
  if (p.length != 2) return key;
  return '${kBulan[int.parse(p[1]) - 1]} ${p[0]}';
}

String monthName(String key) {
  final p = key.split('-');
  if (p.length != 2) return key;
  return kBulan[int.parse(p[1]) - 1];
}

String currentMonthKey() {
  final n = DateTime.now();
  return '${n.year}-${_two(n.month)}';
}

List<String> recentMonthKeys({int count = 12}) {
  final n = DateTime.now();
  return List.generate(count, (i) {
    final d = DateTime(n.year, n.month - i, 1);
    return '${d.year}-${_two(d.month)}';
  });
}

String nowStamp() {
  final n = DateTime.now();
  return '${n.year}-${_two(n.month)}-${_two(n.day)} '
      '${_two(n.hour)}:${_two(n.minute)}:${_two(n.second)}';
}

String stampOf(DateTime n) => '${n.year}-${_two(n.month)}-${_two(n.day)} '
    '${_two(n.hour)}:${_two(n.minute)}:${_two(n.second)}';

DateTime parseStamp(String s) =>
    DateTime.tryParse(s.replaceFirst(' ', 'T')) ?? DateTime.now();

String shortDate(String stamp) {
  final d = parseStamp(stamp);
  return '${d.day} ${kBulan[d.month - 1].substring(0, 3)}';
}

String dayHeader(String stamp) {
  final d = parseStamp(stamp);
  return '${d.day} ${kBulan[d.month - 1]} ${d.year}';
}

String newId() =>
    'T${DateTime.now().microsecondsSinceEpoch}${Random().nextInt(999)}';

class RupiahInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length > 12) digits = digits.substring(0, 12);
    if (digits.isEmpty) return const TextEditingValue(text: '');
    final f = thousands(digits);
    return TextEditingValue(
      text: f,
      selection: TextSelection.collapsed(offset: f.length),
    );
  }
}

/// Evaluator ekspresi sederhana untuk kalkulator: + - * / ( ) dan desimal.
double? evalExpression(String input) {
  final s = input
      .replaceAll(' ', '')
      .replaceAll('×', '*')
      .replaceAll('x', '*')
      .replaceAll('X', '*')
      .replaceAll('÷', '/');
  if (s.isEmpty) return null;
  try {
    return _Parser(s).parse();
  } catch (_) {
    return null;
  }
}

class _Parser {
  final String s;
  int i = 0;
  _Parser(this.s);

  double parse() {
    final v = _expr();
    if (i != s.length) throw const FormatException();
    return v;
  }

  double _expr() {
    var v = _term();
    while (i < s.length && (s[i] == '+' || s[i] == '-')) {
      final op = s[i++];
      final r = _term();
      v = op == '+' ? v + r : v - r;
    }
    return v;
  }

  double _term() {
    var v = _factor();
    while (i < s.length && (s[i] == '*' || s[i] == '/')) {
      final op = s[i++];
      final r = _factor();
      if (op == '/' && r == 0) throw const FormatException();
      v = op == '*' ? v * r : v / r;
    }
    return v;
  }

  double _factor() {
    if (i < s.length && s[i] == '-') {
      i++;
      return -_factor();
    }
    if (i < s.length && s[i] == '(') {
      i++;
      final v = _expr();
      if (i >= s.length || s[i] != ')') throw const FormatException();
      i++;
      return v;
    }
    final st = i;
    final digit = RegExp(r'[0-9.]');
    while (i < s.length && digit.hasMatch(s[i])) {
      i++;
    }
    if (st == i) throw const FormatException();
    return double.parse(s.substring(st, i));
  }
}
