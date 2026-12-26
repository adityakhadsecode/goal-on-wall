import 'dart:math' as math;
import 'dart:ui';

/// A grid of [count] cells that fills the width of an area and never
/// overflows its height.
class GridFit {
  const GridFit(this.count, this.columns, this.cell);

  final int count;
  final int columns;
  final Size cell;

  int get rows => (count / columns).ceil();
  Size get size => Size(columns * cell.width, rows * cell.height);
  double get dot => cell.shortestSide * 0.64;

  Offset center(int i) => Offset(
    (i % columns + 0.5) * cell.width,
    (i ~/ columns + 0.5) * cell.height,
  );

  /// Picks the column count that gives the largest cells. Settles for a
  /// multiple of seven when that costs little, so rows read as whole weeks.
  factory GridFit.largest(int count, Size area) {
    (int, double) best = (7, 0), bestWeek = (7, 0);
    for (var cols = 7; cols <= 84; cols++) {
      final rows = (count / cols).ceil();
      final cell = math.min(area.width / cols, area.height / rows);
      if (cell > best.$2) best = (cols, cell);
      if (cols % 7 == 0 && cell > bestWeek.$2) bestWeek = (cols, cell);
    }
    final cols = bestWeek.$2 >= best.$2 * 0.7 ? bestWeek.$1 : best.$1;
    return GridFit.columns(count, cols, area);
  }

  factory GridFit.columns(int count, int cols, Size area) {
    final rows = (count / cols).ceil();
    final w = area.width / cols;
    return GridFit(count, cols, Size(w, math.min(w, area.height / rows)));
  }
}
