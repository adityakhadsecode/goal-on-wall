import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:goal_on_wall/models/wall_calendar.dart';
import 'package:goal_on_wall/painters/grid_fit.dart';
import 'package:goal_on_wall/painters/wallpaper_painter.dart';

import 'helpers.dart';

const _w = 270, _h = 585;
final _today = DateTime(2026, 8, 19);

/// Pixels of a rendered wallpaper, as 0xAARRGGBB.
Future<int Function(int x, int y)> _draw(WallCalendar c) async {
  final recorder = ui.PictureRecorder();
  WallpaperPainter(
    calendar: c,
    today: _today,
  ).paint(Canvas(recorder), Size(_w.toDouble(), _h.toDouble()));
  final image = await recorder.endRecording().toImage(_w, _h);
  final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  return (x, y) {
    final i = (y * _w + x) * 4;
    return bytes.getUint8(i + 3) << 24 |
        bytes.getUint8(i) << 16 |
        bytes.getUint8(i + 1) << 8 |
        bytes.getUint8(i + 2);
  };
}

void main() {
  setUpAll(loadAppFonts);

  final subjects = {
    'life': goal(
      type: CalendarType.life,
      name: '',
      start: DateTime(1998, 8, 14),
    ),
    'year': goal(type: CalendarType.year, name: ''),
    'three-year goal': goal(start: DateTime(2025), end: DateTime(2027, 12, 31)),
    'two-week goal': goal(
      start: DateTime(2026, 8, 10),
      end: DateTime(2026, 8, 24),
    ),
    'goal not begun': goal(
      start: DateTime(2026, 9, 1),
      end: DateTime(2026, 12, 1),
    ),
    'finished goal': goal(
      start: DateTime(2026, 1, 1),
      end: DateTime(2026, 2, 1),
    ),
  };

  for (final style in WallpaperStyle.values) {
    for (final MapEntry(key: label, value: subject) in subjects.entries) {
      testWidgets('${style.label}, $label: stays clear of clock and edges', (
        tester,
      ) async {
        await tester.runAsync(() async {
          final c = subject.copyWith(style: style);
          final at = await _draw(c);
          final bg = c.look.background;
          var ink = 0;
          for (var y = 0; y < _h; y++) {
            for (var x = 0; x < _w; x++) {
              if (at(x, y) == bg) continue;
              ink++;
              final inside =
                  y >= _h * clockZone - 2 &&
                  y <= _h * (1 - shortcutZone) + 2 &&
                  // The ruler's ticks grow out of the left edge on purpose.
                  (style == WallpaperStyle.ruler || x >= _w * 0.04) &&
                  x <= _w * 0.96;
              if (!inside) fail('drew outside the safe area at $x,$y');
            }
          }
          expect(ink, greaterThan(200));
        });
      });
    }
  }

  testWidgets('a life in dots shows the weeks already lived', (tester) async {
    await tester.runAsync(() async {
      final at = await _draw(
        subjects['life']!.copyWith(
          look: const WallpaperLook(showName: false, showCaption: false),
        ),
      );
      var brightest = 0;
      for (var y = 0; y < _h; y++) {
        for (var x = 0; x < _w; x++) {
          final green = at(x, y) >> 8 & 0xFF;
          if (green > brightest) brightest = green;
        }
      }
      expect(brightest, greaterThan(180));
    });
  });

  test('a grid of any length fits the space it is given', () {
    const area = Size(227, 300);
    for (var n = 1; n <= 4000; n += 7) {
      final fit = GridFit.largest(n, area);
      expect(fit.size.width, lessThanOrEqualTo(area.width + 0.01));
      expect(
        fit.size.height,
        lessThanOrEqualTo(area.height + 0.01),
        reason: '$n days',
      );
      expect(fit.rows * fit.columns, greaterThanOrEqualTo(n));
    }
  });
}
