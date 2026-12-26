import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/wall_calendar.dart';

/// Which calendar is on the phone right now, and how it was put there.
class ActiveWallpaper {
  const ActiveWallpaper({
    required this.calendarId,
    required this.target,
    required this.width,
    required this.height,
  });

  final String calendarId;
  final ScreenTarget target;

  /// Physical pixels of the screen it was made for. The background isolate
  /// has no view to measure, so the size travels with the choice.
  final double width;
  final double height;

  Map<String, dynamic> toJson() => {
    'calendarId': calendarId,
    'target': target.name,
    'width': width,
    'height': height,
  };

  factory ActiveWallpaper.fromJson(Map<String, dynamic> json) =>
      ActiveWallpaper(
        calendarId: json['calendarId'] as String,
        target:
            ScreenTarget.values.asNameMap()[json['target']] ??
            ScreenTarget.lock,
        width: (json['width'] as num).toDouble(),
        height: (json['height'] as num).toDouble(),
      );
}

/// Reads and writes calendars. Shared by the app and the background isolate,
/// so it holds no state of its own.
class CalendarStore {
  static const _keyCalendars = 'gow_v2_calendars';
  static const _keyActive = 'gow_v2_active';

  // Written by the background isolate while the app may be holding the other
  // two, so it lives under its own key.
  static const _keyAppliedAt = 'gow_v2_appliedAt';

  static final _random = Random();

  static String newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
      '${_random.nextInt(1 << 20).toRadixString(36)}';

  /// Loads the saved calendars, converting data from 1.11 and earlier the
  /// first time. The old keys are left alone.
  static Future<List<WallCalendar>> loadCalendars() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey(_keyCalendars)) await _LegacyData(prefs).migrate();

    final raw = prefs.getString(_keyCalendars);
    if (raw == null) return [];
    final out = <WallCalendar>[];
    for (final item in _decodeList(raw)) {
      // One unreadable entry must not take the others down with it.
      try {
        out.add(WallCalendar.fromJson(item as Map<String, dynamic>));
      } catch (_) {}
    }
    return out;
  }

  static Future<void> saveCalendars(List<WallCalendar> calendars) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyCalendars,
      json.encode([for (final c in calendars) c.toJson()]),
    );
  }

  static Future<ActiveWallpaper?> loadActive() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey(_keyCalendars)) await _LegacyData(prefs).migrate();
    final raw = prefs.getString(_keyActive);
    if (raw == null) return null;
    try {
      return ActiveWallpaper.fromJson(json.decode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveActive(ActiveWallpaper? active) async {
    final prefs = await SharedPreferences.getInstance();
    if (active == null) {
      await prefs.remove(_keyActive);
      await prefs.remove(_keyAppliedAt);
    } else {
      await prefs.setString(_keyActive, json.encode(active.toJson()));
    }
  }

  /// When the wallpaper was last drawn and set. Reloads first, because the
  /// background isolate may have written it since this isolate last read.
  static Future<DateTime?> loadAppliedAt() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final raw = prefs.getString(_keyAppliedAt);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  static Future<void> saveAppliedAt(DateTime at) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyAppliedAt, at.toIso8601String());
  }

  static List<dynamic> _decodeList(String raw) {
    try {
      return json.decode(raw) as List<dynamic>;
    } catch (_) {
      return const [];
    }
  }
}

/// Converts what versions up to 1.11 stored: a list of configs with no ids,
/// one separately stored active config, and app-wide wallpaper options.
class _LegacyData {
  _LegacyData(this.prefs);

  final SharedPreferences prefs;

  // Accent and label colours the old app themes fed into wallpapers.
  static const _themeColors = {
    'Forest': (0xFFE8A838, 0xFF9EC043),
    'Ocean': (0xFF00E5FF, 0xFF42A5F5),
    'Sunset': (0xFFFFAB40, 0xFFFF7043),
    'Midnight': (0xFFE040FB, 0xFFB388FF),
    'Rose': (0xFFFFCDD2, 0xFFF06292),
  };

  Future<void> migrate() async {
    final calendars = <WallCalendar>[];
    final raw = prefs.getString('gow_saved_wallpapers');
    if (raw != null) {
      for (final item in CalendarStore._decodeList(raw)) {
        try {
          calendars.add(_calendar(item as Map<String, dynamic>, _look()));
        } catch (_) {}
      }
    }

    final active = _active();
    if (active != null) {
      final i = calendars.indexWhere((c) => _sameCalendar(c, active));
      final String id;
      if (i >= 0) {
        // Same calendar, but the active copy knows its real colours.
        id = calendars[i].id;
        calendars[i] = calendars[i].copyWith(look: active.look);
      } else {
        id = active.id;
        calendars.insert(0, active);
      }
      await CalendarStore.saveActive(
        ActiveWallpaper(
          calendarId: id,
          target: prefs.getString('gow_screenTarget') == 'both'
              ? ScreenTarget.both
              : ScreenTarget.lock,
          width: prefs.getDouble('gow_width') ?? 1080,
          height: prefs.getDouble('gow_height') ?? 2340,
        ),
      );
    }
    await CalendarStore.saveCalendars(calendars);
  }

  static bool _sameCalendar(WallCalendar a, WallCalendar b) =>
      a.type == b.type &&
      a.style == b.style &&
      a.name == b.name &&
      a.target == b.target &&
      a.start == b.start &&
      a.end == b.end;

  WallpaperLook _look({int? today, int? text}) {
    final theme =
        _themeColors[prefs.getString('gow_themeName')] ??
        _themeColors['Forest']!;
    return WallpaperLook(
      today: today ?? prefs.getInt('gow_wallpaperTodayColor') ?? theme.$1,
      text: text ?? prefs.getInt('gow_wallpaperLabelColor') ?? theme.$2,
      showCaption: prefs.getBool('gow_showCaption') ?? true,
      showPercent: prefs.getBool('gow_showPercent') ?? true,
      ringToday: prefs.getBool('gow_showTodayGlow') ?? true,
    );
  }

  WallCalendar? _active() {
    final type = prefs.getInt('gow_calendarType');
    final start = prefs.getString('gow_startDate');
    final end = prefs.getString('gow_endDate');
    if (type == null || start == null || end == null) return null;
    try {
      return _calendar(
        {
          'calendarType': type,
          'wallpaperTheme': prefs.getInt('gow_wallpaperTheme') ?? 1,
          'startDate': start,
          'endDate': end,
          'label': prefs.getString('gow_label'),
        },
        _look(
          today: prefs.getInt('gow_todayColor'),
          text: prefs.getInt('gow_labelColor'),
        ),
      );
    } catch (_) {
      return null;
    }
  }

  static WallCalendar _calendar(Map<String, dynamic> json, WallpaperLook look) {
    final type = CalendarType.values[json['calendarType'] as int];
    final start = DateTime.parse(json['startDate'] as String);
    var name = (json['label'] as String? ?? '').trim();
    var target = '';
    switch (type) {
      case CalendarType.year:
        name = ''; // was the year itself, which now follows the date
      case CalendarType.life:
        if (name == 'Life Calendar') name = '';
      case CalendarType.fitnessGoal:
        // The old form glued the target onto the name and then lost it on
        // the next edit.
        final i = name.lastIndexOf(' · ');
        if (i > 0) {
          target = name.substring(i + 3).trim();
          name = name.substring(0, i).trim();
        }
      case CalendarType.goal || CalendarType.productLaunch:
        break;
    }
    final layout = json['yearLayout'] as int?;
    return WallCalendar(
      id: CalendarStore.newId(),
      type: type,
      name: name,
      target: target,
      start: start,
      end: DateTime.parse(json['endDate'] as String),
      style: WallpaperStyle.values[json['wallpaperTheme'] as int],
      yearLayout: layout == null
          ? YearLayout.months
          : YearLayout.values[layout],
      look: look,
    );
  }
}
