import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:goal_on_wall_android/goal_on_wall_android.dart';

import '../models/progress.dart';
import '../models/wall_calendar.dart';

/// Why a file could not be restored, in words for the person who chose it.
class BackupException implements Exception {
  const BackupException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Everything worth moving to another phone, as one JSON file.
///
/// Which calendar is the wallpaper stays out: that depends on the phone and
/// its screen, and restoring should not change what is on the lock screen.
class Backup {
  const Backup({
    required this.savedAt,
    required this.calendars,
    this.unreadable = 0,
    this.name = '',
    this.birthDate,
    this.paint,
    this.appearance,
    this.dailyRefresh,
  });

  static const _app = 'goal-on-wall';

  /// Raise it only when older versions of the app could not read the result.
  static const _version = 1;

  final DateTime? savedAt;
  final List<WallCalendar> calendars;

  /// Entries in the file that made no sense and were left out.
  final int unreadable;

  final String name;
  final DateTime? birthDate;
  final String? paint;
  final String? appearance;
  final bool? dailyRefresh;

  Uint8List encode() => utf8.encode(
    const JsonEncoder.withIndent('  ').convert({
      'app': _app,
      'version': _version,
      'savedAt': savedAt?.toIso8601String(),
      'calendars': [for (final c in calendars) c.toJson()],
      'settings': {
        'name': name,
        'birthDate': birthDate?.toIso8601String(),
        'paint': paint,
        'appearance': appearance,
        'dailyRefresh': dailyRefresh,
      },
    }),
  );

  /// Reads what [encode] wrote. The file has been out of the app's hands, so
  /// nothing in it is taken on trust. Throws a [BackupException].
  factory Backup.decode(Uint8List bytes, {required DateTime today}) {
    Object? data;
    try {
      data = json.decode(utf8.decode(bytes));
    } on FormatException {
      data = null;
    }
    if (data is! Map<String, dynamic> ||
        data['app'] != _app ||
        data['version'] is! int ||
        data['calendars'] is! List) {
      throw const BackupException('That file is not a Goal on Wall backup.');
    }
    if (data['version'] as int > _version) {
      throw const BackupException(
        'That backup is from a newer version of the app. Update the app first.',
      );
    }

    final calendars = <WallCalendar>[];
    var unreadable = 0;
    for (final item in data['calendars'] as List) {
      final c = _calendar(item);
      c == null ? unreadable++ : calendars.add(c);
    }

    final settings = switch (data['settings']) {
      final Map<String, dynamic> m => m,
      _ => const <String, dynamic>{},
    };
    T? read<T>(String key) => switch (settings[key]) {
      final T v => v,
      _ => null,
    };
    final birth = DateTime.tryParse(read<String>('birthDate') ?? '');
    // The same limits as the birthday picker, which fails outside them.
    final possible =
        birth != null &&
        birth.year >= today.year - 120 &&
        daysBetween(birth, today) >= 0;
    return Backup(
      savedAt: switch (data['savedAt']) {
        final String s => DateTime.tryParse(s),
        _ => null,
      },
      calendars: calendars,
      unreadable: unreadable,
      name: (read<String>('name') ?? '').trim(),
      birthDate: possible ? dateOnly(birth) : null,
      paint: read<String>('paint'),
      appearance: read<String>('appearance'),
      dailyRefresh: read<bool>('dailyRefresh'),
    );
  }

  static WallCalendar? _calendar(Object? item) {
    try {
      final c = WallCalendar.fromJson(item as Map<String, dynamic>);
      // Dates far outside anyone's plans would take forever to draw.
      bool sane(DateTime d) => d.year >= 1800 && d.year <= 2400;
      if (c.id.isEmpty || !sane(c.start) || !sane(c.end)) return null;
      if (c.type.isCountdown && daysBetween(c.start, c.end) < 0) return null;
      return c.copyWith(start: dateOnly(c.start), end: dateOnly(c.end));
    } catch (_) {
      return null;
    }
  }

  static String fileName(DateTime day) =>
      'goal-on-wall-${day.toIso8601String().substring(0, 10)}.json';

  /// Asks where to put the file. False when the person backs out.
  Future<bool> save() => GoalOnWallAndroid.saveFile(
    encode(),
    name: fileName(savedAt ?? DateTime.now()),
    mimeType: 'application/json',
  );

  /// Asks for a file and reads it. Null when the person backs out.
  static Future<Backup?> open({required DateTime today}) async {
    final bytes = await GoalOnWallAndroid.openFile();
    return bytes == null ? null : Backup.decode(bytes, today: today);
  }
}
