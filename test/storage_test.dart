import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:goal_on_wall/models/wall_calendar.dart';
import 'package:goal_on_wall/providers/calendars_model.dart';
import 'package:goal_on_wall/services/calendar_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('data saved by version 1.11', () {
    const marathon = {
      'calendarType': 4,
      'wallpaperTheme': 2,
      'startDate': '2026-01-01T00:00:00.000',
      'endDate': '2026-06-01T00:00:00.000',
      'label': 'Marathon · Sub-4 hours',
    };
    final old = <String, Object>{
      'gow_themeName': 'Ocean',
      'gow_saved_wallpapers': json.encode([
        marathon,
        {
          'calendarType': 1,
          'wallpaperTheme': 1,
          'startDate': '2025-01-01T00:00:00.000',
          'endDate': '2025-12-31T00:00:00.000',
          'label': '2025',
          'yearLayout': 2,
        },
        {'calendarType': 99, 'broken': true},
      ]),
      'gow_calendarType': 4,
      'gow_wallpaperTheme': 2,
      'gow_startDate': '2026-01-01T00:00:00.000',
      'gow_endDate': '2026-06-01T00:00:00.000',
      'gow_label': 'Marathon · Sub-4 hours',
      'gow_screenTarget': 'both',
      'gow_width': 1440.0,
      'gow_height': 3120.0,
      'gow_todayColor': 0xFF00FF00,
      'gow_showPercent': false,
    };

    test('comes across, minus entries that cannot be read', () async {
      SharedPreferences.setMockInitialValues(old);
      final calendars = await CalendarStore.loadCalendars();
      expect(calendars, hasLength(2));

      final run = calendars.first;
      expect(run.type, CalendarType.fitnessGoal);
      expect(run.name, 'Marathon');
      expect(run.target, 'Sub-4 hours');
      expect(run.style, WallpaperStyle.arc);
      expect(run.look.today, 0xFF00FF00);
      expect(run.look.showPercent, isFalse);

      final year = calendars.last;
      expect(year.name, isEmpty, reason: 'follows the current year now');
      expect(year.yearLayout, YearLayout.quarters);
    });

    test('keeps the wallpaper that is on the phone', () async {
      SharedPreferences.setMockInitialValues(old);
      final calendars = await CalendarStore.loadCalendars();
      final active = await CalendarStore.loadActive();
      expect(active!.calendarId, calendars.first.id);
      expect(active.target, ScreenTarget.both);
      expect(active.width, 1440);
    });

    test('is converted once, and the old copy is left alone', () async {
      SharedPreferences.setMockInitialValues(old);
      final first = await CalendarStore.loadCalendars();
      await CalendarStore.saveCalendars([first.last]);
      expect(await CalendarStore.loadCalendars(), [first.last]);
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getString('gow_saved_wallpapers'),
        old['gow_saved_wallpapers'],
      );
    });
  });

  group('CalendarsModel', () {
    var now = DateTime(2026, 8, 19, 10);
    Future<CalendarsModel> model({ActiveWallpaper? active}) async {
      now = DateTime(2026, 8, 19, 10);
      SharedPreferences.setMockInitialValues(
        saved(
          calendars: [
            goal(id: 'a'),
            goal(id: 'b', name: 'Novel'),
          ],
          active: active,
        ),
      );
      final m = CalendarsModel(clock: () => now);
      await m.load();
      return m;
    }

    test('saving an edited calendar replaces it', () async {
      final m = await model();
      await m.save(m.byId('b')!.copyWith(name: 'Novel, second draft'));
      expect(m.calendars, hasLength(2));
      expect(
        (await CalendarStore.loadCalendars()).last.name,
        'Novel, second draft',
      );
    });

    test('deleting can be undone, order and wallpaper included', () async {
      const onPhone = ActiveWallpaper(
        calendarId: 'a',
        target: ScreenTarget.lock,
        width: 1,
        height: 2,
      );
      final m = await model(active: onPhone);
      final before = m.calendars;

      final removal = await m.remove({'a'});
      expect(m.activeCalendar, isNull);
      expect(
        await CalendarStore.loadActive(),
        isNull,
        reason: 'the daily refresh must stop drawing it',
      );

      await m.undo(removal);
      expect(m.calendars, before);
      expect(m.activeCalendar!.id, 'a');
      expect((await CalendarStore.loadActive())!.calendarId, 'a');
    });

    test('moves on to the next day and remembers the last one', () async {
      final m = await model();
      expect(m.previousDay, isNull);
      now = DateTime(2026, 8, 20, 0, 0, 1);
      await m.tick();
      expect(m.today, DateTime(2026, 8, 20));
      expect(m.previousDay, DateTime(2026, 8, 19));
    });

    test('correcting a birthday moves only calendars made from it', () async {
      final m = await model();
      WallCalendar life(String id, DateTime birth) =>
          goal(id: id, type: CalendarType.life, start: birth, end: birth);
      await m.save(life('me', DateTime(1990, 5, 20)));
      await m.save(life('kid', DateTime(2020, 1, 2)));
      await m.moveBirthday(DateTime(1990, 5, 20), DateTime(1990, 5, 21));
      expect(m.byId('me')!.start, DateTime(1990, 5, 21));
      expect(m.byId('kid')!.start, DateTime(2020, 1, 2));
    });
  });
}
