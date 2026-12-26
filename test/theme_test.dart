import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:goal_on_wall/theme/look_presets.dart';
import 'package:goal_on_wall/theme/wall_paint.dart';

void main() {
  for (final paint in WallPaint.values) {
    for (final (mode, s) in [('light', paint.light), ('dark', paint.dark)]) {
      test('${paint.label} $mode: all text reaches 4.5:1', () {
        for (final (name, fg, bg) in [
          ('onWall', s.onWall, s.wall),
          ('onWallSoft', s.onWallSoft, s.wall),
          ('ink', s.ink, s.sheet),
          ('inkSoft', s.inkSoft, s.sheet),
          ('today', s.today, s.sheet),
        ]) {
          expect(contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: name);
        }
      });
    }
    test('${paint.label} has matching wallpaper colours', () {
      expect(presetFor(paint).name, paint.label);
    });
  }

  for (final p in lookPresets) {
    test('${p.name} wallpaper is legible', () {
      final bg = Color(p.background);
      expect(contrast(Color(p.text), bg), greaterThanOrEqualTo(4.5));
      expect(contrast(Color(p.marks), bg), greaterThanOrEqualTo(4.5));
      expect(contrast(Color(p.today), bg), greaterThanOrEqualTo(3));
    });
  }

  test('every swatch has a name', () {
    expect(swatchNames, hasLength(swatches.length));
  });
}
