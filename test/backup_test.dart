import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:goal_on_wall/models/wall_calendar.dart';
import 'package:goal_on_wall/providers/calendars_model.dart';
import 'package:goal_on_wall/services/backup.dart';
import 'package:goal_on_wall/services/calendar_store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

final _today = DateTime(2026, 8, 19);

Backup _decode(Object? data) =>
    Backup.decode(utf8.encode(json.encode(data)), today: _today);

Map<String, dynamic> _file({
  List<Object?> calendars = const [],
  Map<String, Object?> settings = const {},
  int version = 1,
}) => {
  'app': 'goal-on-wall',
  'version': version,
  'calendars': calendars,
  'settings': settings,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the file', () {
    test('gives back what went in', () {
      final life = goal(
        id: 'l',
        name: 'Zoë 🎉',
        type: CalendarType.life,
        start: DateTime(1990, 5, 20),
      ).copyWith(look: const WallpaperLook(today: 0xFF00FF00, showName: false));
      final back = Backup.decode(
        Backup(
          savedAt: DateTime(2026, 8, 19, 10),
          calendars: [goal(), life],
          name: 'Zoë',
          birthDate: DateTime(1990, 5, 20),
          paint: 'Ocean',
          appearance: 'dark',
          dailyRefresh: false,
        ).encode(),
        today: _today,
      );
      expect(back.calendars, [goal(), life]);
      expect(back.unreadable, 0);
      expect(back.savedAt, DateTime(2026, 8, 19, 10));
      expect(back.name, 'Zoë');
      expect(back.birthDate, DateTime(1990, 5, 20));
      expect(back.paint, 'Ocean');
      expect(back.appearance, 'dark');
      expect(back.dailyRefresh, isFalse);
    });

    test('is turned down when it is something else', () {
      for (final bytes in [
        Uint8List(0),
        Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]),
        utf8.encode('[]'),
        utf8.encode('{"calendars": []}'),
      ]) {
        expect(
          () => Backup.decode(bytes, today: _today),
          throwsA(isA<BackupException>()),
        );
      }
    });

    test('from a newer app asks for an update', () {
      expect(
        () => _decode(_file(version: 2)),
        throwsA(
          isA<BackupException>().having(
            (e) => e.message,
            'message',
            contains('Update the app'),
          ),
        ),
      );
    });

    test('loses only the entries that make no sense', () {
      final back = _decode(
        _file(
          calendars: [
            goal().toJson(),
            'nonsense',
            {'id': 'x', 'type': 'unknown'},
            goal(start: DateTime(2026, 9), end: DateTime(2026, 8)).toJson(),
            goal(end: DateTime(9999)).toJson(),
          ],
          settings: {'name': 7, 'birthDate': '2090-01-01', 'paint': null},
        ),
      );
      expect(back.calendars, [goal()]);
      expect(back.unreadable, 4);
      expect(back.name, isEmpty);
      expect(back.birthDate, isNull);
    });
  });

  group('restoring', () {
    Future<CalendarsModel> model(List<WallCalendar> calendars) async {
      SharedPreferences.setMockInitialValues(saved(calendars: calendars));
      final m = CalendarsModel(clock: () => _today);
      await m.load();
      return m;
    }

    test('adds what is missing, once', () async {
      final m = await model([goal()]);
      final backup = [goal(), goal(id: 'b', name: 'Novel')];
      expect(await m.restore(backup), 1);
      expect(m.calendars, backup);
      expect(await CalendarStore.loadCalendars(), backup);
      expect(await m.restore(backup), 0);
      expect(m.calendars, hasLength(2));
    });

    test('never replaces a calendar changed since', () async {
      final m = await model([goal(name: 'Changed')]);
      expect(await m.restore([goal()]), 1);
      expect(m.calendars.map((c) => c.name), ['Changed', 'City marathon']);
      expect(m.calendars.map((c) => c.id).toSet(), hasLength(2));
      expect(await m.restore([goal()]), 0);
    });
  });

  group('in Settings', () {
    setUpAll(loadAppFonts);

    /// Runs [body] as on Android, answering file calls with [answer].
    Future<void> onAndroid(
      WidgetTester tester,
      Object? Function(MethodCall) answer,
      Future<void> Function() body,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final messenger = tester.binding.defaultBinaryMessenger;
      const android = MethodChannel('goal_on_wall/android');
      messenger.setMockMethodCallHandler(
        android,
        (call) async => call.method.endsWith('File') ? answer(call) : null,
      );
      try {
        await body();
      } finally {
        messenger.setMockMethodCallHandler(android, null);
        debugDefaultTargetPlatformOverride = null;
      }
    }

    Future<void> tap(WidgetTester tester, String label) async {
      final finder = find.text(label).last;
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    testWidgets('a backup made on one phone sets up another', (tester) async {
      Uint8List? file;
      await onAndroid(
        tester,
        (call) {
          if (call.method == 'openFile') return file;
          file = (call.arguments as Map)['bytes'] as Uint8List;
          return true;
        },
        () async {
          await pumpApp(
            tester,
            prefs: saved(
              calendars: [goal()],
              extra: {'gow_userName': 'Sam', 'gow_themeName': 'Ocean'},
            ),
          );
          await tap(tester, 'Settings');
          await tap(tester, 'Back up');
          expect(find.text('1 calendar backed up.'), findsOneWidget);

          await tester.pumpWidget(const SizedBox());
          final model = await pumpApp(tester);
          await tap(tester, 'Settings');
          await tap(tester, 'Restore');
          expect(find.text('City marathon'), findsOneWidget);
          await tap(tester, 'Restore');
          expect(find.text('1 calendar added.'), findsOneWidget);
          expect(model.calendars, [goal()]);
          expect(
            find.widgetWithText(TextField, 'Sam', skipOffstage: false),
            findsOneWidget,
          );
          final prefs = await SharedPreferences.getInstance();
          expect(prefs.getString('gow_themeName'), 'Ocean');
        },
      );
    });

    testWidgets('a phone in use keeps its own name', (tester) async {
      final file = Backup(
        savedAt: null,
        calendars: [goal(id: 'b', name: 'Novel')],
        name: 'Someone else',
      ).encode();
      await onAndroid(tester, (_) => file, () async {
        final model = await pumpApp(
          tester,
          prefs: saved(calendars: [goal()], extra: {'gow_userName': 'Sam'}),
        );
        await tap(tester, 'Settings');
        await tap(tester, 'Restore');
        await tap(tester, 'Restore');
        expect(model.calendars, hasLength(2));
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('gow_userName'), 'Sam');
      });
    });

    testWidgets('backing out says nothing, a wrong file says so', (
      tester,
    ) async {
      Uint8List? file;
      await onAndroid(tester, (_) => file, () async {
        final model = await pumpApp(tester, prefs: saved(calendars: [goal()]));
        await tap(tester, 'Settings');
        await tap(tester, 'Restore');
        expect(find.byType(SnackBar), findsNothing);
        expect(find.byType(AlertDialog), findsNothing);

        file = utf8.encode('hello');
        await tap(tester, 'Restore');
        expect(
          find.textContaining('not a Goal on Wall backup'),
          findsOneWidget,
        );
        expect(model.calendars, [goal()]);
      });
    });
  });
}
