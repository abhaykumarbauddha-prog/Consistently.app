/// Pure-Dart calendar date helper using UTC midnights so DST transitions
/// never shift day arithmetic.
abstract final class LocalDate {
  static final RegExp _pattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  static DateTime parse(String key) {
    final match = _pattern.firstMatch(key);
    if (match == null) {
      throw FormatException('Invalid YYYY-MM-DD date key: $key');
    }
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final dt = DateTime.utc(year, month, day);
    if (dt.year != year || dt.month != month || dt.day != day) {
      throw FormatException('Non-existent calendar date: $key');
    }
    return dt;
  }

  static String format(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String monthKey(String dateKey) => dateKey.substring(0, 7);

  static String addDays(String dateKey, int days) {
    final dt = parse(dateKey);
    return format(DateTime.utc(dt.year, dt.month, dt.day + days));
  }

  /// Returns ISO weekday: 1 = Monday .. 7 = Sunday.
  static int weekday(String dateKey) => parse(dateKey).weekday;

  /// Returns the start date key of the week containing [dateKey], using
  /// [weekStartDay] (1 = Monday .. 7 = Sunday).
  static String startOfWeek(
    String dateKey, {
    int weekStartDay = DateTime.monday,
  }) {
    if (weekStartDay < 1 || weekStartDay > 7) {
      throw ArgumentError.value(
        weekStartDay,
        'weekStartDay',
        'Must be between 1 (Monday) and 7 (Sunday).',
      );
    }
    final currentWeekday = weekday(dateKey);
    final delta = (currentWeekday - weekStartDay + 7) % 7;
    return addDays(dateKey, -delta);
  }

  /// Difference in calendar days (`end - start`).
  static int daysBetween(String startKey, String endKey) {
    final start = parse(startKey);
    final end = parse(endKey);
    return end.difference(start).inDays;
  }

  /// Generates inclusive list of date keys from [startKey] to [endKey].
  static List<String> rangeInclusive(String startKey, String endKey) {
    final count = daysBetween(startKey, endKey);
    if (count < 0) return const <String>[];
    final start = parse(startKey);
    return List<String>.generate(
      count + 1,
      (int i) => format(DateTime.utc(start.year, start.month, start.day + i)),
      growable: false,
    );
  }

  static String max(String a, String b) => a.compareTo(b) >= 0 ? a : b;

  static String min(String a, String b) => a.compareTo(b) <= 0 ? a : b;
}
