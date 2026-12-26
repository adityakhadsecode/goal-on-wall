import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:goal_on_wall/models/wall_calendar.dart';
import 'package:goal_on_wall/providers/calendars_model.dart';
import 'package:goal_on_wall/providers/settings_model.dart';
import 'package:goal_on_wall/services/calendar_store.dart';
import 'package:goal_on_wall/services/home_widget.dart';
import 'package:goal_on_wall/theme/wall_paint.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

/// What the widget should say, worked out by the app's own code.
Map<String, Object> _answers(Map<String, dynamic> input) {
  final today = DateTime.parse(input['today'] as String);
  final c = WallCalendar(
    id: '',
    type: CalendarType.values.byName(input['type'] as String),
    start: DateTime.parse(input['start'] as String),
    end: DateTime.parse(input['end'] as String),
  );
  final h = c.headlineOn(today);
  final onTheDay = h.figure == '0' && h.unit == 'today is the day';
  return {
    for (final k in ['type', 'start', 'end', 'today']) k: input[k] as String,
    'figure': onTheDay ? 'Today' : h.figure,
    'unit': onTheDay ? 'is the day' : h.unit,
    'percent': c.progressOn(today).percent,
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The Android tests read the same file, so app and widget cannot disagree.
  test('the widget’s test cases match what the app says', () {
    final cases = json.decode(
      File('packages/goal_on_wall_android/test_cases/counts.json')
          .readAsStringSync(),
    ) as List;
    expect(cases, isNotEmpty);
    for (final c in cases.cast<Map<String, dynamic>>()) {
      expect(c, _answers(c));
    }
  });

  group('keeps the widget up to date', () {
    final sent = <Map<String, dynamic>>[];
    late SettingsModel settings;
    late CalendarsModel calendars;

    Future<void> start(Map<String, Object> prefs) async {
      sent.clear();
      SharedPreferences.setMockInitialValues(prefs);
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const channel = MethodChannel('goal_on_wall/android');
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'updateWidget');
        sent.add(json.decode(call.arguments as String) as Map<String, dynamic>);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      settings = SettingsModel();
      calendars = CalendarsModel(clock: () => DateTime(2026, 8, 19));
      await settings.load();
      await calendars.load();
      HomeWidget(settings: settings, calendars: calendars).start();
      await pumpEventQueue();
    }

    test('with the calendar on the phone, not the nearest one', () async {
      await start(
        saved(
          calendars: [
            goal(id: 'soon', name: 'Soon', end: DateTime(2026, 8, 20)),
            goal(name: '  '),
          ],
          active: const ActiveWallpaper(
            calendarId: 'goal',
            target: ScreenTarget.lock,
            width: 100,
            height: 200,
          ),
        ),
      );
      expect(sent.single['name'], 'My goal');
      expect(sent.single['end'], '2026-9-30');
      expect(
        (sent.single['light'] as List).first,
        WallPaint.forest.light.sheet.toARGB32(),
      );
    });

    test('with the year when nothing is saved', () async {
      await start(saved());
      expect(sent.single['type'], 'year');
      expect(sent.single['name'], '');
    });

    test('and only when something it shows has changed', () async {
      await start(saved(calendars: [goal()]));
      await settings.setName('Asha');
      await calendars.save(goal(id: 'later', end: DateTime(2027)));
      expect(sent, hasLength(1));

      await calendars.save(goal(name: 'Half marathon'));
      await settings.setPaint(WallPaint.rose);
      await calendars.remove({'goal'});
      await pumpEventQueue();
      expect(sent.map((s) => s['name']), [
        'City marathon',
        'Half marathon',
        'Half marathon',
        'City marathon', // the later one, now the nearest
      ]);
      expect(sent.last['end'], '2027-1-1');
    });
  });
}
