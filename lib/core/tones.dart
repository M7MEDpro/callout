import 'package:flutter/widgets.dart';

/// A service pad: white on top, yellow underneath, and everything written in
/// carbon blue. Yellow means "press this" or "this is done", nothing else.
abstract final class Tones {
  static const bench = Color(0xFFD9E0E8);
  static const benchDeep = Color(0xFFC3CDD8);
  static const sheet = Color(0xFFFDFDFC);
  static const sheetBack = Color(0xFFE9ECF3);
  static const canary = Color(0xFFFAD94E);
  static const canaryDeep = Color(0xFFE6BF2B);
  static const copy = Color(0xFFFCE98F);
  static const carbon = Color(0xFF222F78);
  static const soft = Color(0xFF515A85);
  static const rule = Color(0xFFCFD6E2);
  static const stop = Color(0xFF9B3413);
}

TextStyle type(
  double size, {
  double weight = 450,
  Color color = Tones.carbon,
  double height = 1.25,
  double tracking = 0,
}) => TextStyle(
  fontFamily: 'AtkinsonHyperlegibleNext',
  fontSize: size,
  height: height,
  letterSpacing: tracking,
  color: color,
  decoration: TextDecoration.none,
  fontWeight: FontWeight.values[((weight / 100).round() - 1).clamp(0, 8)],
  fontVariations: [FontVariation('wght', weight.clamp(200, 800))],
  fontFeatures: const [FontFeature.tabularFigures()],
);

/// Whole dollars when it is whole dollars.
String money(int cents) {
  final whole = '${cents ~/ 100}'.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (m) => '${m[1]},',
  );
  return cents % 100 == 0
      ? '\$$whole'
      : '\$$whole.${'${cents % 100}'.padLeft(2, '0')}';
}

String clock(DateTime t) => '${t.hour}:${'${t.minute}'.padLeft(2, '0')}';

String count(int n, String one, [String? many]) =>
    n == 1 ? '1 $one' : '$n ${many ?? '${one}s'}';

String span_(Duration d) {
  final m = d.inMinutes;
  if (m < 60) return '$m min';
  return m % 60 == 0 ? '${m ~/ 60} h' : '${m ~/ 60} h ${m % 60} min';
}

const _days = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday', //
];
const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December', //
];
String longDay(DateTime d) =>
    '${_days[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}';
