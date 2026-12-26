import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:goal_on_wall/main.dart';
import 'package:goal_on_wall/models/wall_calendar.dart';
import 'package:goal_on_wall/providers/calendars_model.dart';
import 'package:goal_on_wall/providers/settings_model.dart';
import 'package:goal_on_wall/services/calendar_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Widget tests draw boxes instead of letters unless fonts are loaded.
Future<void> loadAppFonts() async {
  Future<ByteData> read(String path) async =>
      ByteData.sublistView(await File(path).readAsBytes());
  await (FontLoader(
    'Archivo',
  )..addFont(read('assets/fonts/Archivo.ttf'))).load();
}

WallCalendar goal({
  String id = 'goal',
  String name = 'City marathon',
  DateTime? start,
  DateTime? end,
  CalendarType type = CalendarType.goal,
}) => WallCalendar(
  id: id,
  type: type,
  name: name,
  start: start ?? DateTime(2026, 7, 1),
  end: end ?? DateTime(2026, 9, 30),
);

/// Preferences as the app stores them.
Map<String, Object> saved({
  List<WallCalendar> calendars = const [],
  ActiveWallpaper? active,
  Map<String, Object> extra = const {},
}) => {
  'gow_v2_calendars': json.encode([for (final c in calendars) c.toJson()]),
  if (active != null) 'gow_v2_active': json.encode(active.toJson()),
  ...extra,
};

/// Starts the whole app on a phone-sized screen, on a fixed day.
Future<CalendarsModel> pumpApp(
  WidgetTester tester, {
  Map<String, Object> prefs = const {'gow_v2_calendars': '[]'},
  DateTime? now,
  Size size = const Size(390, 844),
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(prefs);
  final settings = SettingsModel();
  final calendars = CalendarsModel(
    clock: () => now ?? DateTime(2026, 8, 19, 10),
  );
  await settings.load();
  await calendars.load();
  await tester.pumpWidget(
    GoalOnWallApp(settings: settings, calendars: calendars),
  );
  await tester.pump();
  return calendars;
}
