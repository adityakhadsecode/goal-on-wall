import 'package:flutter_test/flutter_test.dart';
import 'package:goal_on_wall/models/progress.dart';
import 'package:goal_on_wall/models/wall_calendar.dart';

import 'helpers.dart';

void main() {
  group('Progress', () {
    Progress on(DateTime today) => Progress(
      start: DateTime(2026, 3, 1),
      end: DateTime(2026, 3, 10),
      today: today,
    );

    test('counts both the first and the last day', () {
      expect(on(DateTime(2026, 3, 1)).totalDays, 10);
    });

    test('today is not behind you until it is over', () {
      final first = on(DateTime(2026, 3, 1, 23, 59));
      expect(first.elapsedDays, 0);
      expect(first.todayIndex, 0);
      expect(first.daysLeft, 9);
    });

    test('reaches 100% only after the last day', () {
      final last = on(DateTime(2026, 3, 10));
      expect(last.daysLeft, 0);
      expect(last.percent, 90);
      final after = on(DateTime(2026, 3, 11));
      expect(after.phase, Phase.finished);
      expect(after.percent, 100);
      expect(after.daysSinceEnd, 1);
      expect(after.todayIndex, isNull);
    });

    test('a period that has not begun has no today', () {
      final before = on(DateTime(2026, 2, 26));
      expect(before.phase, Phase.upcoming);
      expect(before.daysUntilStart, 3);
      expect(before.elapsedDays, 0);
      expect(before.todayIndex, isNull);
    });

    test('daysBetween ignores time of day and clock changes', () {
      // Spans the March change in both the US and Europe. Run the suite with
      // TZ=America/New_York to see the naive subtraction lose a day.
      expect(daysBetween(DateTime(2026, 3, 1), DateTime(2026, 4, 2)), 32);
      expect(daysBetween(DateTime(2026, 3, 1, 23), DateTime(2026, 3, 2, 1)), 1);
    });
  });

  group('LifeWeeks', () {
    test('every row starts on a birthday', () {
      final birth = DateTime(1990, 5, 20);
      for (final age in [0, 1, 29, 36]) {
        final l = LifeWeeks(birth: birth, today: DateTime(1990 + age, 5, 20));
        expect(l.age, age);
        expect(l.weeksLived, age * 52);
      }
      final eve = LifeWeeks(birth: birth, today: DateTime(2026, 5, 19));
      expect(eve.age, 35);
      expect(eve.weekOfYear, 51);
    });

    test('someone born on 29 February has a birthday every year', () {
      final birth = DateTime(2000, 2, 29);
      expect(LifeWeeks(birth: birth, today: DateTime(2025, 2, 28)).age, 24);
      expect(LifeWeeks(birth: birth, today: DateTime(2025, 3, 1)).age, 25);
    });

    test('nobody runs off the end of the grid', () {
      final l = LifeWeeks(birth: DateTime(1930), today: DateTime(2026, 12, 31));
      expect(l.years, 100);
      expect(l.weeksLived, lessThan(l.totalWeeks));
    });
  });

  group('WallCalendar', () {
    test('a year calendar rolls over on 1 January', () {
      final c = goal(type: CalendarType.year, name: '');
      expect(c.titleOn(DateTime(2026, 12, 31)), '2026');
      expect(
        c.headlineOn(DateTime(2026, 12, 26)),
        const Headline('5', 'days left'),
      );
      expect(c.titleOn(DateTime(2027, 1, 1)), '2027');
      expect(c.progressOn(DateTime(2027, 1, 1)).percent, 0);
    });

    test('headlines read as sentences in every phase', () {
      final c = goal(start: DateTime(2026, 5, 10), end: DateTime(2026, 5, 20));
      expect(c.captionOn(DateTime(2026, 5, 9)), '1 day to the start');
      expect(c.captionOn(DateTime(2026, 5, 19)), startsWith('1 day left'));
      expect(
        c.captionOn(DateTime(2026, 5, 20)),
        startsWith('Today is the day'),
      );
      expect(c.captionOn(DateTime(2026, 5, 22)), '2 days since');
    });

    test('survives a round trip through JSON', () {
      final c = goal(type: CalendarType.fitnessGoal).copyWith(
        target: 'Under 4 hours',
        style: WallpaperStyle.ruler,
        yearLayout: YearLayout.quarters,
        look: const WallpaperLook(marks: 0xFF123456, showCaption: false),
      );
      expect(WallCalendar.fromJson(c.toJson()), c);
    });
  });
}
