import 'package:intl/intl.dart';

/// Whole calendar days from [a] to [b], ignoring time of day.
///
/// Goes through UTC on purpose: subtracting local midnights loses a day
/// whenever a daylight-saving change falls in between.
int daysBetween(DateTime a, DateTime b) => DateTime.utc(
  b.year,
  b.month,
  b.day,
).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

/// Midnight at the start of [d]'s day.
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// [d] moved by whole calendar days.
DateTime addDays(DateTime d, int days) =>
    DateTime(d.year, d.month, d.day + days);

final _thousands = NumberFormat.decimalPattern('en');

/// 1409 → "1,409".
String formatCount(int n) => _thousands.format(n);

/// "1 day", "12 days", "1,409 weeks".
String plural(int n, String unit) =>
    '${formatCount(n)} $unit${n == 1 ? '' : 's'}';

enum Phase { upcoming, running, finished }

/// Where [today] falls inside a period whose first and last days both count.
class Progress {
  Progress({
    required DateTime start,
    required DateTime end,
    required DateTime today,
  }) : start = dateOnly(start),
       end = dateOnly(end),
       today = dateOnly(today);

  final DateTime start;
  final DateTime end;
  final DateTime today;

  late final int totalDays = () {
    final n = daysBetween(start, end) + 1;
    return n < 1 ? 1 : n;
  }();

  late final Phase phase = today.isBefore(start)
      ? Phase.upcoming
      : today.isAfter(end)
      ? Phase.finished
      : Phase.running;

  /// Full days behind us. Today is not counted until it is over.
  late final int elapsedDays = daysBetween(
    start,
    today,
  ).clamp(0, totalDays).toInt();

  /// Days still to come after today; 0 on the last day.
  late final int daysLeft = daysBetween(today, end).clamp(0, totalDays).toInt();

  /// Index of today's cell, or null when today is outside the period.
  int? get todayIndex => phase == Phase.running ? elapsedDays : null;

  int get daysUntilStart =>
      phase == Phase.upcoming ? daysBetween(today, start) : 0;

  int get daysSinceEnd => phase == Phase.finished ? daysBetween(end, today) : 0;

  /// 0.0 – 1.0.
  double get fraction => elapsedDays / totalDays;

  /// Rounded down, so 100% only ever means finished.
  int get percent => (fraction * 100).floor();
}

/// A life laid out as one row per year of age and 52 weeks per row, so every
/// row starts on a birthday instead of drifting by a day or two each year.
class LifeWeeks {
  LifeWeeks({required DateTime birth, required DateTime today})
    : birth = dateOnly(birth),
      today = dateOnly(today);

  static const weeksPerYear = 52;
  static const defaultYears = 80;

  final DateTime birth;
  final DateTime today;

  /// Completed years of age.
  late final int age = () {
    final years = today.year - birth.year;
    final before = today.isBefore(birthday(years));
    return (before ? years - 1 : years).clamp(0, 150).toInt();
  }();

  /// 80 rows, or the next full decade for anyone who has outlived them.
  late final int years = spanFor(age);

  static int spanFor(int age) =>
      age < defaultYears ? defaultYears : (age ~/ 10 + 1) * 10;

  /// The day [age] years are completed.
  DateTime birthday(int age) =>
      DateTime(birth.year + age, birth.month, birth.day);

  /// Week of the current year of age, 0 – 51.
  late final int weekOfYear = (daysBetween(birthday(age), today) ~/ 7)
      .clamp(0, weeksPerYear - 1)
      .toInt();

  int get weeksLived => age * weeksPerYear + weekOfYear;
  int get totalWeeks => years * weeksPerYear;
  int get daysLived => daysBetween(birth, today).clamp(0, 1 << 31).toInt();
}
