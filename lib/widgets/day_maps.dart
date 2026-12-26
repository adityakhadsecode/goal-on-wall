import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../models/progress.dart';
import '../painters/grid_fit.dart';
import '../theme/app_theme.dart';
import '../theme/type.dart';
import '../theme/wall_paint.dart';

/// A start-to-end bar with today marked on it.
class ProgressRule extends StatelessWidget {
  const ProgressRule({super.key, required this.progress});

  final Progress progress;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${progress.percent}% of the time has passed',
    child: CustomPaint(
      size: const Size.fromHeight(22),
      painter: _ProgressRulePainter(progress, context.shades),
    ),
  );
}

class _ProgressRulePainter extends CustomPainter {
  const _ProgressRulePainter(this.progress, this.shades);

  final Progress progress;
  final Shades shades;

  @override
  void paint(Canvas canvas, Size size) {
    const ticks = 52;
    final done = progress.fraction * ticks;
    final step = size.width / (ticks - 1);
    final paint = Paint()..strokeWidth = 2;
    for (var i = 0; i < ticks; i++) {
      final tall = i % 13 == 0 || i == ticks - 1;
      final x = (i * step).clamp(1.0, size.width - 1);
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x, size.height - (tall ? 15 : 9)),
        paint..color = i < done ? shades.ink : shades.rule,
      );
    }
    if (progress.phase == Phase.running) {
      final x = (progress.fraction * size.width).clamp(2.0, size.width - 2);
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        Paint()
          ..color = shades.today
          ..strokeWidth = 4,
      );
    }
  }

  @override
  bool shouldRepaint(_ProgressRulePainter old) =>
      old.progress.today != progress.today ||
      old.progress.end != progress.end ||
      old.progress.start != progress.start ||
      old.shades != shades;
}

/// Every day of a period as one dot.
class DayMap extends StatelessWidget {
  const DayMap({super.key, required this.progress, this.maxHeight = 300});

  final Progress progress;
  final double maxHeight;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final fit = GridFit.largest(
        progress.totalDays,
        Size(box.maxWidth, maxHeight),
      );
      return Semantics(
        label:
            '${plural(progress.elapsedDays, 'day')} gone, '
            '${plural(progress.daysLeft, 'day')} to go',
        child: CustomPaint(
          size: Size(box.maxWidth, fit.size.height),
          painter: _CellsPainter(
            centers: [for (var i = 0; i < fit.count; i++) fit.center(i)],
            done: progress.elapsedDays,
            now: progress.todayIndex,
            dot: math.min(fit.dot, 14),
            shades: context.shades,
          ),
        ),
      );
    },
  );
}

/// A life as one row per year of age, with the age written every ten rows.
class LifeMap extends StatelessWidget {
  const LifeMap({super.key, required this.life});

  final LifeWeeks life;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const gutter = 26.0;
      final cell = (box.maxWidth - gutter) / LifeWeeks.weeksPerYear;
      return Semantics(
        label:
            '${plural(life.weeksLived, 'week')} lived of '
            '${formatCount(life.totalWeeks)}',
        child: CustomPaint(
          size: Size(box.maxWidth, cell * life.years),
          painter: _CellsPainter(
            centers: [
              for (var i = 0; i < life.totalWeeks; i++)
                Offset(
                  gutter + (i % LifeWeeks.weeksPerYear + 0.5) * cell,
                  (i ~/ LifeWeeks.weeksPerYear + 0.5) * cell,
                ),
            ],
            done: life.weeksLived,
            now: life.weeksLived,
            dot: cell * 0.68,
            rowLabels: {
              for (var age = 0; age < life.years; age += 10)
                '$age': (age + 0.5) * cell,
            },
            shades: context.shades,
          ),
        ),
      );
    },
  );
}

class _CellsPainter extends CustomPainter {
  const _CellsPainter({
    required this.centers,
    required this.done,
    required this.now,
    required this.dot,
    required this.shades,
    this.rowLabels = const {},
  });

  final List<Offset> centers;
  final int done;
  final int? now;
  final double dot;
  final Shades shades;
  final Map<String, double> rowLabels;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = dot;
    final split = math.min(done, centers.length);
    canvas.drawPoints(
      ui.PointMode.points,
      centers.sublist(0, split),
      paint..color = shades.ink,
    );
    canvas.drawPoints(
      ui.PointMode.points,
      centers.sublist(split),
      paint..color = shades.rule,
    );
    final at = now;
    if (at != null && at < centers.length) {
      canvas.drawCircle(
        centers[at],
        math.max(dot * 0.62, 3.2),
        Paint()..color = shades.today,
      );
    }
    rowLabels.forEach((label, y) {
      final p = TextPainter(
        text: TextSpan(
          text: label,
          style: archivo(
            size: 11,
            weight: 600,
            color: shades.inkSoft,
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      p.paint(canvas, Offset(0, math.max(0, y - p.height / 2)));
      p.dispose();
    });
  }

  @override
  bool shouldRepaint(_CellsPainter old) =>
      old.done != done ||
      old.centers.length != centers.length ||
      old.dot != dot ||
      old.shades != shades;
}

/// One month, laid out by weekday like a printed calendar.
class MonthMap extends StatelessWidget {
  const MonthMap({
    super.key,
    required this.month,
    required this.today,
    required this.selected,
    required this.marked,
    required this.onSelect,
  });

  final DateTime month;
  final DateTime today;
  final DateTime selected;

  /// Days something is due.
  final Set<DateTime> marked;
  final ValueChanged<DateTime> onSelect;

  static const _header = 24.0;

  @override
  Widget build(BuildContext context) {
    // Follows the same first weekday as the date pickers.
    final firstWeekday = MaterialLocalizations.of(context)
        .firstDayOfWeekIndex; // 0 = Sunday
    final lead = (month.weekday % 7 - firstWeekday) % 7;
    final days = DateTime(month.year, month.month + 1, 0).day;
    final gone = daysBetween(month, today).clamp(0, days).toInt();
    final due = marked
        .where((d) => d.year == month.year && d.month == month.month)
        .length;

    return LayoutBuilder(
      builder: (context, box) {
        final cell = box.maxWidth / 7;
        return Semantics(
          button: true,
          label:
              '${DateFormat('MMMM yyyy').format(month)}, '
              '$gone of $days days gone'
              '${due == 0 ? '' : ', ${plural(due, 'deadline')}'}',
          onTap: () => onSelect(month),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) {
              final col = (d.localPosition.dx / cell).floor().clamp(0, 6);
              final row = ((d.localPosition.dy - _header) / cell).floor().clamp(
                0,
                5,
              );
              final day = (row * 7 + col - lead + 1).clamp(1, days).toInt();
              onSelect(DateTime(month.year, month.month, day));
            },
            child: CustomPaint(
              size: Size(box.maxWidth, _header + cell * 6),
              painter: _MonthPainter(
                month: month,
                today: today,
                selected: selected,
                marked: marked,
                lead: lead,
                days: days,
                shades: context.shades,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MonthPainter extends CustomPainter {
  const _MonthPainter({
    required this.month,
    required this.today,
    required this.selected,
    required this.marked,
    required this.lead,
    required this.days,
    required this.shades,
  });

  final DateTime month;
  final DateTime today;
  final DateTime selected;
  final Set<DateTime> marked;
  final int lead;
  final int days;
  final Shades shades;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 7;
    final current = month.year == today.year && month.month == today.month;
    final label = TextPainter(
      text: TextSpan(
        text: DateFormat('MMM').format(month),
        style: archivo(
          size: 13,
          weight: 700,
          height: 1,
          color: current ? shades.today : shades.ink,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(canvas, Offset(cell * 0.2, 2));
    label.dispose();

    for (var d = 1; d <= days; d++) {
      final date = DateTime(month.year, month.month, d);
      final i = lead + d - 1;
      final c = Offset(
        (i % 7 + 0.5) * cell,
        MonthMap._header + (i ~/ 7 + 0.5) * cell,
      );
      final isToday = date == today;
      final isDue = marked.contains(date);
      canvas.drawCircle(
        c,
        cell * (isToday ? 0.42 : 0.31),
        Paint()
          ..color = isToday
              ? shades.today
              : date.isBefore(today)
              ? shades.ink
              : shades.rule,
      );
      if (isDue) {
        canvas.drawCircle(
          c,
          cell * 0.17,
          Paint()..color = date.isBefore(today) ? shades.sheet : shades.ink,
        );
      }
      if (date == selected) {
        canvas.drawCircle(
          c,
          cell * 0.52,
          Paint()
            ..color = shades.ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_MonthPainter old) =>
      old.month != month ||
      old.today != today ||
      old.selected != selected ||
      old.marked != marked ||
      old.shades != shades;
}
