import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:goal_on_wall_android/goal_on_wall_android.dart';

import '../models/wall_calendar.dart';
import '../providers/calendars_model.dart';
import '../providers/settings_model.dart';
import '../theme/wall_paint.dart';

/// Keeps the home-screen widget showing what the Today page shows.
///
/// Only the calendar and its colours cross over. The widget does its own
/// counting, so it can turn the page at midnight without the app.
class HomeWidget {
  HomeWidget({required this.settings, required this.calendars});

  final SettingsModel settings;
  final CalendarsModel calendars;
  String? _sent;

  void start() {
    settings.addListener(_send);
    calendars.addListener(_send);
    _send();
  }

  Future<void> _send() async {
    final next = snapshot(calendars.front, settings);
    if (next == _sent) return;
    _sent = next;
    try {
      await GoalOnWallAndroid.updateWidget(next);
    } catch (e) {
      // The app is fine without its widget. Try again on the next change.
      if (_sent == next) _sent = null;
      debugPrint('Could not update the widget: $e');
    }
  }

  @visibleForTesting
  static String snapshot(WallCalendar c, SettingsModel settings) {
    final name = c.name.trim();
    return json.encode({
      'type': c.type.name,
      // The year is its own name, and only the widget knows which year it is
      // by the time it draws.
      'name': name.isEmpty && c.type != CalendarType.year
          ? c.type.fallbackName
          : name,
      'start': _date(c.start),
      'end': _date(c.end),
      'appearance': settings.appearance.name,
      'light': _colors(settings.paint.light),
      'dark': _colors(settings.paint.dark),
    });
  }

  static String _date(DateTime d) => '${d.year}-${d.month}-${d.day}';

  static List<int> _colors(Shades s) => [
    for (final Color c in [
      s.sheet,
      s.ink,
      s.inkSoft,
      s.rule,
      s.today,
      s.binding,
    ])
      c.toARGB32(),
  ];

  /// Whether the app may offer to add the widget itself.
  static Future<bool> canAdd() async {
    try {
      return await GoalOnWallAndroid.canPinWidget();
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// False when the home screen would not take the request.
  static Future<bool> add() async {
    try {
      return await GoalOnWallAndroid.pinWidget();
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
