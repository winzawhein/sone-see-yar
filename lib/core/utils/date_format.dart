/// Lightweight date/number formatting helpers (no `intl` dependency).
///
/// API timestamps are ISO-8601 and displayed in Asia/Yangon (UTC+06:30).
library;

const _yangonOffset = Duration(hours: 6, minutes: 30);

const _months = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const _myanmarMonths = <String>[
  'ဇန်',
  'ဖေ',
  'မတ်',
  'ဧပြီ',
  'မေ',
  'ဇွန်',
  'ဇူလိုင်',
  'ဩ',
  'စက်',
  'အောက်',
  'နို',
  'ဒီ',
];

DateTime toYangon(DateTime date) =>
    date.isUtc ? date.add(_yangonOffset) : date.toUtc().add(_yangonOffset);

String _two(int value) => value.toString().padLeft(2, '0');

/// Formats an API date in Yangon local time.
///
/// Supported tokens: `yyyy`, `yy`, `MMM`, `MM`, `dd`, `d`, `HH`, `mm`.
String formatYangon(DateTime? value, {String pattern = 'd MMM yyyy'}) {
  if (value == null) return '';
  final date = toYangon(value);
  return pattern
      .replaceAll('yyyy', date.year.toString().padLeft(4, '0'))
      .replaceAll('yy', _two(date.year % 100))
      .replaceAll('MMM', _months[date.month - 1])
      .replaceAll('MM', _two(date.month))
      .replaceAll('dd', _two(date.day))
      .replaceAll('d', date.day.toString())
      .replaceAll('HH', _two(date.hour))
      .replaceAll('mm', _two(date.minute));
}

/// Formats an API date in Yangon local time with localized month names.
///
/// Supported tokens: `yyyy`, `yy`, `MMM`, `MM`, `dd`, `d`, `HH`, `mm`.
String formatYangonLocalized(
  DateTime? value, {
  String locale = 'en',
  String pattern = 'd MMM yyyy, HH:mm',
}) {
  if (value == null) return '';
  final date = toYangon(value);
  if (locale == 'zh') {
    pattern = pattern.replaceAll('d MMM yyyy', 'yyyy年${date.month}月d日');
  }
  final month = locale == 'my'
      ? _myanmarMonths[date.month - 1]
      : _months[date.month - 1];
  return pattern
      .replaceAll('yyyy', date.year.toString().padLeft(4, '0'))
      .replaceAll('yy', _two(date.year % 100))
      .replaceAll('MMM', month)
      .replaceAll('MM', _two(date.month))
      .replaceAll('dd', _two(date.day))
      .replaceAll('d', date.day.toString())
      .replaceAll('HH', _two(date.hour))
      .replaceAll('mm', _two(date.minute));
}

/// Parses a date-only API value (`YYYY-MM-DD`) without applying an offset.
DateTime? parseDateOnly(String? value) {
  if (value == null) return null;
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(value);
  if (match == null) return DateTime.tryParse(value);
  return DateTime(
    int.parse(match.group(1)!),
    int.parse(match.group(2)!),
    int.parse(match.group(3)!),
  );
}

/// Formats a date-only point from dashboard/chart payloads.
String formatChartDate(DateTime? date) {
  if (date == null) return '';
  return '${_two(date.month)}/${_two(date.day)}';
}

String formatCount(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return value < 0 ? '-$buffer' : buffer.toString();
}

String formatPercent(num? value) {
  if (value == null) return '–';
  final formatted = value.abs().toStringAsFixed(1);
  if (value > 0) return '+$formatted%';
  if (value < 0) return '-$formatted%';
  return '$formatted%';
}

String formatPoints(int points) => points == 1 ? '1 point' : '$points points';

typedef ProfileDateFormatter = String Function(DateTime? date);
