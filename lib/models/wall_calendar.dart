import 'package:intl/intl.dart';

import 'progress.dart';

// The order of the first entries in these enums is part of the format that
// versions up to 1.11 saved to disk (by index). Only ever append.
enum CalendarType {
  life('Life', 'My life'),
  year('Year', 'This year'),
  goal('Goal', 'My goal'),
  productLaunch('Launch', 'My launch'),
  fitnessGoal('Training', 'My training');

  const CalendarType(this.label, this.fallbackName);

  final String label;
  final String fallbackName;

  /// Types that count down between two dates the user picks.
  bool get isCountdown => this != life && this != year;
}

enum WallpaperStyle {
  flow('Path'),
  dots('Dots'),
  arc('Dial'),
  count('Number'),
  ruler('Ruler');

  const WallpaperStyle(this.label);
  final String label;
}

enum YearLayout {
  days('Days'),
  months('Months'),
  quarters('Quarters');

  const YearLayout(this.label);
  final String label;
}

enum ScreenTarget {
  lock('Lock screen'),
  home('Home screen'),
  both('Both screens');

  const ScreenTarget(this.label);
  final String label;
}

T _byName<T extends Enum>(List<T> values, Object? name, T fallback) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}

/// Colours and toggles for one calendar's wallpaper. Colours are ARGB ints so
/// the background isolate can read them without touching the UI layer.
class WallpaperLook {
  const WallpaperLook({
    this.background = 0xFF0D0D0D,
    this.marks = 0xFFFFFFFF,
    this.today = 0xFFFF5A3C,
    this.text = 0xFFFFFFFF,
    this.showName = true,
    this.showCaption = true,
    this.showPercent = true,
    this.ringToday = true,
    this.clearOfClock = true,
  });

  final int background;

  /// Time already lived. Time to come is the same colour, faded.
  final int marks;
  final int today;
  final int text;
  final bool showName;
  final bool showCaption;
  final bool showPercent;
  final bool ringToday;

  /// Keep the artwork below the lock-screen clock.
  final bool clearOfClock;

  WallpaperLook copyWith({
    int? background,
    int? marks,
    int? today,
    int? text,
    bool? showName,
    bool? showCaption,
    bool? showPercent,
    bool? ringToday,
    bool? clearOfClock,
  }) => WallpaperLook(
    background: background ?? this.background,
    marks: marks ?? this.marks,
    today: today ?? this.today,
    text: text ?? this.text,
    showName: showName ?? this.showName,
    showCaption: showCaption ?? this.showCaption,
    showPercent: showPercent ?? this.showPercent,
    ringToday: ringToday ?? this.ringToday,
    clearOfClock: clearOfClock ?? this.clearOfClock,
  );

  bool sameColors(WallpaperLook o) =>
      background == o.background &&
      marks == o.marks &&
      today == o.today &&
      text == o.text;

  Map<String, dynamic> toJson() => {
    'background': background,
    'marks': marks,
    'today': today,
    'text': text,
    'showName': showName,
    'showCaption': showCaption,
    'showPercent': showPercent,
    'ringToday': ringToday,
    'clearOfClock': clearOfClock,
  };

  factory WallpaperLook.fromJson(Map<String, dynamic> json) {
    const d = WallpaperLook();
    return WallpaperLook(
      background: json['background'] as int? ?? d.background,
      marks: json['marks'] as int? ?? d.marks,
      today: json['today'] as int? ?? d.today,
      text: json['text'] as int? ?? d.text,
      showName: json['showName'] as bool? ?? d.showName,
      showCaption: json['showCaption'] as bool? ?? d.showCaption,
      showPercent: json['showPercent'] as bool? ?? d.showPercent,
      ringToday: json['ringToday'] as bool? ?? d.ringToday,
      clearOfClock: json['clearOfClock'] as bool? ?? d.clearOfClock,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is WallpaperLook &&
      sameColors(other) &&
      showName == other.showName &&
      showCaption == other.showCaption &&
      showPercent == other.showPercent &&
      ringToday == other.ringToday &&
      clearOfClock == other.clearOfClock;

  @override
  int get hashCode => Object.hash(
    background,
    marks,
    today,
    text,
    showName,
    showCaption,
    showPercent,
    ringToday,
    clearOfClock,
  );
}

/// The one figure that sums a calendar up, and what it counts.
class Headline {
  const Headline(this.figure, this.unit);
  final String figure;
  final String unit;

  @override
  bool operator ==(Object other) =>
      other is Headline && other.figure == figure && other.unit == unit;

  @override
  int get hashCode => Object.hash(figure, unit);
}

/// One saved calendar: what it counts and how its wallpaper looks.
class WallCalendar {
  const WallCalendar({
    required this.id,
    required this.type,
    required this.start,
    required this.end,
    this.name = '',
    this.target = '',
    this.style = WallpaperStyle.dots,
    this.yearLayout = YearLayout.months,
    this.look = const WallpaperLook(),
  });

  final String id;
  final CalendarType type;
  final String name;

  /// Free-text target for training calendars, e.g. "Sub-4 hours".
  final String target;

  /// First day (the birth date for life calendars). Unused for year calendars.
  final DateTime start;

  /// Last day. Only countdown types use it; the others derive theirs.
  final DateTime end;

  final WallpaperStyle style;
  final YearLayout yearLayout;
  final WallpaperLook look;

  WallCalendar copyWith({
    String? id,
    String? name,
    String? target,
    DateTime? start,
    DateTime? end,
    WallpaperStyle? style,
    YearLayout? yearLayout,
    WallpaperLook? look,
  }) => WallCalendar(
    id: id ?? this.id,
    type: type,
    name: name ?? this.name,
    target: target ?? this.target,
    start: start ?? this.start,
    end: end ?? this.end,
    style: style ?? this.style,
    yearLayout: yearLayout ?? this.yearLayout,
    look: look ?? this.look,
  );

  /// Year calendars always follow the current year, so one set in December
  /// starts over on 1 January instead of sticking at 100%.
  Progress progressOn(DateTime today) => switch (type) {
    CalendarType.year => Progress(
      start: DateTime(today.year),
      end: DateTime(today.year, 12, 31),
      today: today,
    ),
    CalendarType.life => () {
      final life = lifeOn(today);
      return Progress(
        start: start,
        end: addDays(life.birthday(life.years), -1),
        today: today,
      );
    }(),
    _ => Progress(start: start, end: end, today: today),
  };

  LifeWeeks lifeOn(DateTime today) => LifeWeeks(birth: start, today: today);

  String titleOn(DateTime today) {
    if (name.trim().isNotEmpty) return name.trim();
    return type == CalendarType.year ? '${today.year}' : type.fallbackName;
  }

  Headline headlineOn(DateTime today) {
    final p = progressOn(today);
    if (type == CalendarType.life) {
      final weeks = lifeOn(today).weeksLived;
      return Headline(
        formatCount(weeks),
        weeks == 1 ? 'week lived' : 'weeks lived',
      );
    }
    switch (p.phase) {
      case Phase.upcoming:
        final n = p.daysUntilStart;
        return Headline(
          formatCount(n),
          n == 1 ? 'day to the start' : 'days to the start',
        );
      case Phase.finished:
        final n = p.daysSinceEnd;
        return Headline(formatCount(n), n == 1 ? 'day since' : 'days since');
      case Phase.running:
        final n = p.daysLeft;
        if (n == 0) return const Headline('0', 'today is the day');
        return Headline(formatCount(n), n == 1 ? 'day left' : 'days left');
    }
  }

  /// The line under the artwork.
  String captionOn(DateTime today, {bool percent = true}) {
    final p = progressOn(today);
    final h = headlineOn(today);
    final lead =
        p.phase == Phase.running && p.daysLeft == 0 && type != CalendarType.life
        ? 'Today is the day'
        : '${h.figure} ${h.unit}';
    // A percentage says nothing before the start or after the end.
    return percent && p.phase == Phase.running
        ? '$lead  ·  ${p.percent}%'
        : lead;
  }

  String shareTextOn(DateTime today) {
    final title = titleOn(today);
    final suffix = type == CalendarType.fitnessGoal && target.trim().isNotEmpty
        ? ' (${target.trim()})'
        : '';
    return '$title$suffix: ${captionOn(today)}\n\nMade with Goal on Wall';
  }

  /// "3 Jan – 12 Jun 2027", or the birth date for a life.
  String periodOn(DateTime today) {
    final full = DateFormat('d MMM yyyy');
    if (type == CalendarType.life) return 'Born ${full.format(start)}';
    final p = progressOn(today);
    final from = p.start.year == p.end.year
        ? DateFormat('d MMM').format(p.start)
        : full.format(p.start);
    return '$from – ${full.format(p.end)}';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'name': name,
    'target': target,
    'start': start.toIso8601String(),
    'end': end.toIso8601String(),
    'style': style.name,
    'yearLayout': yearLayout.name,
    'look': look.toJson(),
  };

  factory WallCalendar.fromJson(Map<String, dynamic> json) => WallCalendar(
    id: json['id'] as String,
    type: CalendarType.values.byName(json['type'] as String),
    name: json['name'] as String? ?? '',
    target: json['target'] as String? ?? '',
    start: DateTime.parse(json['start'] as String),
    end: DateTime.parse(json['end'] as String),
    style: _byName(WallpaperStyle.values, json['style'], WallpaperStyle.dots),
    yearLayout: _byName(
      YearLayout.values,
      json['yearLayout'],
      YearLayout.months,
    ),
    look: json['look'] is Map<String, dynamic>
        ? WallpaperLook.fromJson(json['look'] as Map<String, dynamic>)
        : const WallpaperLook(),
  );

  /// The same in everything but its id.
  bool sameContent(WallCalendar other) => copyWith(id: other.id) == other;

  @override
  bool operator ==(Object other) =>
      other is WallCalendar &&
      id == other.id &&
      type == other.type &&
      name == other.name &&
      target == other.target &&
      start == other.start &&
      end == other.end &&
      style == other.style &&
      yearLayout == other.yearLayout &&
      look == other.look;

  @override
  int get hashCode =>
      Object.hash(id, type, name, target, start, end, style, yearLayout, look);
}
