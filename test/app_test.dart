import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:goal_on_wall/models/wall_calendar.dart';
import 'package:goal_on_wall/services/calendar_store.dart';
import 'package:goal_on_wall/widgets/tear_off_pad.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

const _onLockScreen = ActiveWallpaper(
  calendarId: 'goal',
  target: ScreenTarget.lock,
  width: 270,
  height: 585,
);

/// Buttons can be below the fold on a small screen.
Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

Future<void> _openTab(WidgetTester tester, String label) =>
    _tap(tester, find.text(label).last);

void main() {
  setUpAll(loadAppFonts);

  testWidgets('a new user sees the real year, and nothing made up', (
    tester,
  ) async {
    await pumpApp(tester, now: DateTime(2026, 12, 26));
    expect(find.text('5'), findsOneWidget);
    expect(find.text('days left'), findsOneWidget);

    await _openTab(tester, 'Year & life');
    await _tap(tester, find.text('Life'));
    expect(find.text('Add your birthday'), findsOneWidget);
    expect(find.text('weeks lived'), findsNothing);
  });

  testWidgets('make a goal, then edit it, and there is still one', (
    tester,
  ) async {
    final model = await pumpApp(tester);
    await _tap(tester, find.byTooltip('New calendar'));
    await _tap(tester, find.text('Goal'));
    await tester.enterText(find.byType(TextField).first, 'Learn to swim');
    await _tap(tester, find.text('30 days'));
    await _tap(tester, find.text('Save'));

    expect(model.calendars.single.name, 'Learn to swim');
    expect(find.text('30'), findsOneWidget, reason: 'on the front page');

    await _tap(tester, find.text('Learn to swim'));
    await _tap(tester, find.text('Edit'));
    await tester.enterText(find.byType(TextField).first, 'Learn to dive');
    await _tap(tester, find.text('Style'));
    await _tap(tester, find.bySemanticsLabel('Ruler'));
    await _tap(tester, find.text('Save'));

    expect(model.calendars.single.name, 'Learn to dive');
    expect(model.calendars.single.style, WallpaperStyle.ruler);
  });

  testWidgets('leaving the editor with changes asks first', (tester) async {
    final model = await pumpApp(tester, prefs: saved(calendars: [goal()]));
    await _tap(tester, find.text('City marathon'));
    await _tap(tester, find.text('Edit'));
    await tester.enterText(find.byType(TextField).first, 'Something else');
    await _tap(tester, find.byTooltip('Close'));
    expect(find.text('Discard changes?'), findsOneWidget);

    await _tap(tester, find.text('Keep editing'));
    expect(find.text('Something else'), findsWidgets);
    await _tap(tester, find.byTooltip('Close'));
    await _tap(tester, find.text('Discard'));
    expect(model.calendars.single.name, 'City marathon');
  });

  testWidgets('delete from the grid, then undo', (tester) async {
    final model = await pumpApp(
      tester,
      prefs: saved(
        calendars: [
          goal(),
          goal(id: 'b', name: 'Novel'),
        ],
      ),
    );
    await _openTab(tester, 'Calendars');
    await tester.longPress(find.bySemanticsLabel(RegExp('^Novel')));
    await tester.pumpAndSettle();
    expect(find.text('1 selected'), findsOneWidget);

    await _tap(tester, find.byTooltip('Delete selected'));
    expect(model.calendars.single.name, 'City marathon');
    await _tap(tester, find.text('Undo'));
    expect(model.calendars.map((c) => c.name), ['City marathon', 'Novel']);
  });

  testWidgets('a birthday can be taken back out', (tester) async {
    await pumpApp(
      tester,
      prefs: {...saved(), 'gow_birthDate': '1998-08-14T00:00:00.000'},
    );
    await _openTab(tester, 'Settings');
    expect(find.text('14 August 1998'), findsOneWidget);
    await _tap(tester, find.byTooltip('Remove birthday'));
    expect(find.text('14 August 1998'), findsNothing);
  });

  testWidgets('a goal shows up on the year map on its last day', (
    tester,
  ) async {
    await pumpApp(
      tester,
      prefs: saved(calendars: [goal(end: DateTime(2026, 8, 21))]),
    );
    await _openTab(tester, 'Year & life');
    await _tap(tester, find.byTooltip('Day after'));
    await _tap(tester, find.byTooltip('Day after'));
    expect(
      find.text('In 2 days  ·  Last day of City marathon'),
      findsOneWidget,
    );
  });

  testWidgets('yesterday’s page tears off once', (tester) async {
    final model = await pumpApp(
      tester,
      prefs: {
        ...saved(calendars: [goal()], active: _onLockScreen),
        'gow_lastOpened': '2026-08-18T00:00:00.000',
      },
    );
    await tester.pump();
    expect(find.text('Tuesday 18 August'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('Tuesday 18 August'), findsNothing);
    expect(find.text('Wednesday 19 August'), findsOneWidget);
    expect(model.previousDay, isNull);
  });

  testWidgets('with animations off the page is simply today’s', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpApp(
      tester,
      prefs: {
        ...saved(calendars: [goal()]),
        'gow_lastOpened': '2026-08-18T00:00:00.000',
      },
    );
    await tester.pump();
    expect(find.byType(TearOffPad), findsOneWidget);
    expect(find.text('Tuesday 18 August'), findsNothing);
  });

  testWidgets('sets the wallpaper on Android', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final calls = <MethodCall>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    const android = MethodChannel('goal_on_wall/android');
    messenger.setMockMethodCallHandler(android, (call) async {
      if (call.method == 'setWallpaper') calls.add(call);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(android, null));

    try {
      final model = await pumpApp(tester, prefs: saved(calendars: [goal()]));
      await _tap(tester, find.text('Put this on your lock screen'));
      await tester.tap(find.text('Lock screen'));
      await tester.pump();
      // Drawing and writing the image happen outside the test clock.
      for (var i = 0; i < 40 && model.active == null; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump(const Duration(milliseconds: 500));

      expect(calls.single.arguments, containsPair('lock', true));
      expect(calls.single.arguments, containsPair('home', false));
      expect(model.activeCalendar!.name, 'City marathon');
      expect(
        find.textContaining('It moves on by itself every day'),
        findsOneWidget,
      );
      expect(
        find.textContaining('On your lock screen, drawn today'),
        findsOneWidget,
      );
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('settings offers the widget where the phone allows it', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final calls = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    const android = MethodChannel('goal_on_wall/android');
    messenger.setMockMethodCallHandler(android, (call) async {
      calls.add(call.method);
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(android, null));
    try {
      await pumpApp(tester);
      await _openTab(tester, 'Settings');
      await _tap(tester, find.text('Add the widget'));
      expect(calls, ['canPinWidget', 'pinWidget']);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('a baby’s first week is not a deadline', (tester) async {
    await pumpApp(
      tester,
      prefs: saved(
        calendars: [
          goal(type: CalendarType.life, start: DateTime(2026, 8, 17)),
        ],
      ),
    );
    expect(find.text('weeks lived'), findsOneWidget);
    expect(find.text('is the day'), findsNothing);
  });

  for (final (label, size, scale) in const [
    ('a small phone', Size(320, 568), 1.0),
    ('text at double size', Size(360, 740), 2.0),
    ('a wide window', Size(1200, 800), 1.0),
  ]) {
    testWidgets('nothing overflows on $label', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(
        tester,
        size: size,
        prefs: {
          ...saved(
            calendars: [
              goal(name: 'A goal with quite a long name for a phone'),
              goal(id: 'l', type: CalendarType.life, start: DateTime(1990)),
              goal(id: 'y', type: CalendarType.year, name: ''),
            ],
            active: _onLockScreen,
          ),
          'gow_birthDate': '1990-01-01T00:00:00.000',
          'gow_v2_appliedAt': '2026-08-19T00:01:00.000',
        },
      );
      for (final tab in ['Calendars', 'Year & life', 'Settings', 'Today']) {
        await _openTab(tester, tab);
      }
      await _tap(tester, find.text('Edit'));
      for (final tab in ['Style', 'Colour', 'Layout']) {
        await _tap(tester, find.text(tab));
      }
      expect(tester.takeException(), isNull);
    });
  }
}
