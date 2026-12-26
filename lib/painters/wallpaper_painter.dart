import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';

import '../models/progress.dart';
import '../models/wall_calendar.dart';
import '../theme/type.dart';
import 'grid_fit.dart';

/// Share of the screen height taken by the lock-screen clock at the top and
/// by the fingerprint reader and shortcuts at the bottom.
const clockZone = 0.31;
const shortcutZone = 0.14;

/// Draws a calendar's wallpaper at any size. The same code draws thumbnails,
/// the editor preview and the full-size image, so they cannot disagree.
class WallpaperPainter extends CustomPainter {
  WallpaperPainter({required this.calendar, required this.today})
    : look = calendar.look,
      progress = calendar.progressOn(today);

  final WallCalendar calendar;
  final DateTime today;
  final WallpaperLook look;
  final Progress progress;

  Color get _bg => Color(look.background);
  Color get _marks => Color(look.marks);
  Color get _ahead => Color(look.marks).withValues(alpha: 0.17);
  Color get _today => Color(look.today);
  Color get _text => Color(look.text);
  Color get _textSoft => Color(look.text).withValues(alpha: 0.68);

  bool get _isLife => calendar.type == CalendarType.life;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawColor(_bg, BlendMode.src);

    final w = size.width;
    final top = size.height * (look.clearOfClock ? clockZone : 0.09);
    final bottom =
        size.height * (1 - (look.clearOfClock ? shortcutZone : 0.09));
    final frame = Rect.fromLTRB(w * 0.08, top, w * 0.92, bottom);

    switch (calendar.style) {
      case WallpaperStyle.dots:
        _paintDots(canvas, frame, w);
      case WallpaperStyle.flow:
        _paintPath(canvas, frame, w);
      case WallpaperStyle.arc:
        _paintDial(canvas, frame, w);
      case WallpaperStyle.count:
        _paintNumber(canvas, frame, w);
      case WallpaperStyle.ruler:
        _paintRuler(canvas, frame, w);
    }
    canvas.restore();
  }

  // ── Text ─────────────────────────────────────────────────────────────────

  TextPainter _layout(
    String text,
    TextStyle style,
    double maxWidth, {
    TextAlign align = TextAlign.left,
  }) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: ui.TextDirection.ltr,
    textAlign: align,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: maxWidth);

  TextPainter _name(double w, double maxWidth) => _layout(
    calendar.titleOn(today),
    archivo(size: w * 0.052, weight: 700, color: _text, height: 1.2),
    maxWidth,
  );

  TextPainter _caption(String text, double w, double maxWidth) => _layout(
    text,
    archivo(size: w * 0.038, weight: 500, color: _textSoft, height: 1.25),
    maxWidth,
  );

  /// Stacks name, artwork and caption, centred in [frame]. [measure] is given
  /// the room left for the artwork and returns how much of it is used.
  void _stack(
    Canvas canvas,
    Rect frame,
    double w, {
    required Size Function(Size room) measure,
    required void Function(Rect art) paint,
  }) {
    final gap = w * 0.045;
    final name = look.showName ? _name(w, frame.width) : null;
    final caption = look.showCaption
        ? _caption(
            calendar.captionOn(today, percent: look.showPercent),
            w,
            frame.width,
          )
        : null;
    final head = name == null ? 0.0 : name.height + gap;
    final foot = caption == null ? 0.0 : caption.height + gap;

    final art = measure(Size(frame.width, frame.height - head - foot));
    var y = frame.top + (frame.height - head - art.height - foot) / 2;
    if (name != null) {
      name.paint(canvas, Offset(frame.left, y));
      y += head;
    }
    paint(Rect.fromLTWH(frame.left, y, art.width, art.height));
    caption?.paint(canvas, Offset(frame.left, y + art.height + gap));
  }

  // ── Dots ─────────────────────────────────────────────────────────────────

  /// Draws a run of cells: past, today, still to come.
  void _drawCells(
    Canvas canvas,
    List<Offset> centers,
    int done,
    int? now,
    double dot,
    double w,
  ) {
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = dot;
    final past = centers.sublist(0, math.min(done, centers.length));
    final ahead = <Offset>[
      for (var i = done; i < centers.length; i++)
        if (i != now) centers[i],
    ];
    canvas.drawPoints(ui.PointMode.points, past, paint..color = _marks);
    canvas.drawPoints(ui.PointMode.points, ahead, paint..color = _ahead);
    if (now != null && now < centers.length) {
      _drawToday(canvas, centers[now], dot, w);
    }
  }

  /// Today, ringed like a date circled on a wall calendar. The ring stays
  /// inside its own cell, except on grids so fine that it would vanish.
  void _drawToday(Canvas canvas, Offset at, double dot, double w) {
    if (!look.ringToday) {
      canvas.drawCircle(at, dot * 0.56, Paint()..color = _today);
      return;
    }
    final r = math.max(dot * 0.76, w * 0.0135);
    canvas.drawCircle(at, r, Paint()..color = _today);
    canvas.drawCircle(at, r * 0.8, Paint()..color = _bg);
    canvas.drawCircle(at, r * 0.54, Paint()..color = _today);
  }

  void _paintDots(Canvas canvas, Rect frame, double w) {
    if (_isLife) return _paintLifeDots(canvas, frame, w);
    if (calendar.type == CalendarType.year) {
      switch (calendar.yearLayout) {
        case YearLayout.months:
          return _paintMonths(canvas, frame, w);
        case YearLayout.quarters:
          return _paintQuarters(canvas, frame, w);
        case YearLayout.days:
          break;
      }
    }
    // Past four years or so, days get too small to see. Count weeks instead.
    final perCell = progress.totalDays > 1500 ? 7 : 1;
    final count = (progress.totalDays / perCell).ceil();
    final done = progress.phase == Phase.finished
        ? count
        : progress.elapsedDays ~/ perCell;
    final now = progress.phase == Phase.running ? done : null;

    late GridFit grid;
    _stack(
      canvas,
      frame,
      w,
      measure: (room) => (grid = GridFit.largest(count, room)).size,
      paint: (art) => _drawCells(
        canvas,
        [for (var i = 0; i < count; i++) art.topLeft + grid.center(i)],
        done,
        now,
        grid.dot,
        w,
      ),
    );
  }

  void _paintLifeDots(Canvas canvas, Rect frame, double w) {
    final life = calendar.lifeOn(today);
    const cols = LifeWeeks.weeksPerYear;
    final breaks = (life.years - 1) ~/ 10; // a small gap after each decade
    late double cellW, cellH;
    _stack(
      canvas,
      frame,
      w,
      measure: (room) {
        cellW = room.width / cols;
        cellH = math.min(cellW, room.height / (life.years + breaks * 0.7));
        return Size(room.width, cellH * (life.years + breaks * 0.7));
      },
      paint: (art) => _drawCells(
        canvas,
        [
          for (var y = 0; y < life.years; y++)
            for (var x = 0; x < cols; x++)
              Offset(
                art.left + (x + 0.5) * cellW,
                art.top + (y + y ~/ 10 * 0.7 + 0.5) * cellH,
              ),
        ],
        life.weeksLived,
        life.weeksLived,
        math.min(cellW, cellH) * 0.66,
        w,
      ),
    );
  }

  void _paintMonths(Canvas canvas, Rect frame, double w) {
    final year = today.year;
    late double blockW, blockH, cell;
    final label = w * 0.034;
    _stack(
      canvas,
      frame,
      w,
      measure: (room) {
        final gapX = room.width * 0.075;
        cell = math.min(
          (room.width - gapX * 2) / 21,
          (room.height / 4 - label * 2.6) / 6,
        );
        blockW = (room.width + gapX) / 3;
        blockH = cell * 6 + label * 2.6;
        return Size(room.width, blockH * 4 - label);
      },
      paint: (art) {
        final centers = <Offset>[];
        for (var m = 0; m < 12; m++) {
          final x = art.left + m % 3 * blockW;
          final y = art.top + m ~/ 3 * blockH;
          final first = DateTime(year, m + 1);
          final current = m + 1 == today.month;
          _layout(
            DateFormat.MMM().format(first),
            archivo(
              size: label,
              weight: current ? 750 : 550,
              color: current ? _text : _textSoft,
              height: 1,
            ),
            blockW,
          ).paint(canvas, Offset(x, y));
          final lead = first.weekday - 1; // Monday first
          for (var d = 0; d < DateTime(year, m + 2, 0).day; d++) {
            centers.add(
              Offset(
                x + ((lead + d) % 7 + 0.5) * cell,
                y + label * 1.5 + ((lead + d) ~/ 7 + 0.5) * cell,
              ),
            );
          }
        }
        _drawCells(
          canvas,
          centers,
          progress.elapsedDays,
          progress.todayIndex,
          cell * 0.66,
          w,
        );
      },
    );
  }

  void _paintQuarters(Canvas canvas, Rect frame, double w) {
    final year = today.year;
    final label = w * 0.034;
    late double rowH, blockH, cell;
    final gutter = w * 0.05;
    _stack(
      canvas,
      frame,
      w,
      measure: (room) {
        cell = (room.width - gutter) / 31;
        rowH = math.min(cell * 2.1, (room.height / 4 - label * 2.8) / 3);
        blockH = rowH * 3 + label * 2.8;
        return Size(room.width, blockH * 4 - label);
      },
      paint: (art) {
        final centers = <Offset>[];
        for (var m = 0; m < 12; m++) {
          final block = art.top + m ~/ 3 * blockH;
          if (m % 3 == 0) {
            final current = (today.month - 1) ~/ 3 == m ~/ 3;
            _layout(
              'Q${m ~/ 3 + 1}',
              archivo(
                size: label,
                weight: current ? 750 : 550,
                color: current ? _text : _textSoft,
                height: 1,
              ),
              art.width,
            ).paint(canvas, Offset(art.left, block));
          }
          final y = block + label * 1.7 + (m % 3 + 0.5) * rowH;
          final initial = _layout(
            DateFormat.MMM().format(DateTime(year, m + 1))[0],
            archivo(
              size: label * 0.8,
              weight: 500,
              color: _textSoft,
              height: 1,
            ),
            gutter,
          );
          initial.paint(canvas, Offset(art.left, y - initial.height / 2));
          for (var d = 0; d < DateTime(year, m + 2, 0).day; d++) {
            centers.add(Offset(art.left + gutter + (d + 0.5) * cell, y));
          }
        }
        _drawCells(
          canvas,
          centers,
          progress.elapsedDays,
          progress.todayIndex,
          cell * 0.72,
          w,
        );
      },
    );
  }

  // ── Path ─────────────────────────────────────────────────────────────────

  /// Points along the way worth naming, as (fraction, label).
  List<(double, String)> get _stops {
    if (_isLife) {
      final years = calendar.lifeOn(today).years;
      return [for (var y = 10; y < years; y += 10) (y / years, '$y')];
    }
    if (calendar.type == CalendarType.year) {
      return [
        for (var m = 1; m <= 12; m++)
          (
            daysBetween(DateTime(today.year), DateTime(today.year, m)) /
                progress.totalDays,
            DateFormat.MMM().format(DateTime(today.year, m))[0],
          ),
      ];
    }
    return const [(0.25, '25%'), (0.5, '50%'), (0.75, '75%')];
  }

  /// A winding track, like a board game. The travelled part is solid.
  void _paintPath(Canvas canvas, Rect frame, double w) {
    const rows = 5;
    final track = w * 0.085;
    _stack(
      canvas,
      frame,
      w,
      measure: (room) => Size(
        room.width,
        math.min(room.height, track + (rows - 1) * w * 0.27),
      ),
      paint: (art) {
        final step = (art.height - track) / (rows - 1);
        final r = step / 2;
        final left = art.left + track / 2, right = art.right - track / 2;
        final path = Path()..moveTo(left, art.top + track / 2);
        for (var i = 0; i < rows; i++) {
          final y = art.top + track / 2 + i * step;
          final rightward = i.isEven;
          final last = i == rows - 1;
          final x = rightward
              ? (last ? right : right - r)
              : (last ? left : left + r);
          path.lineTo(x, y);
          if (!last) {
            path.arcToPoint(
              Offset(x, y + step),
              radius: Radius.circular(r),
              clockwise: rightward,
            );
          }
        }

        final metric = path.computeMetrics().first;
        final line = Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = track;
        // One opaque colour, so the round caps do not double up where the
        // travelled part overlaps the rest.
        canvas.drawPath(path, line..color = Color.alphaBlend(_ahead, _bg));
        final at = metric.length * progress.fraction;
        if (at > 0) {
          canvas.drawPath(metric.extractPath(0, at), line..color = _marks);
        }

        // Keep labels off the marker.
        for (final (f, label) in _stops) {
          final d = math.max(metric.length * f, 0.0);
          if ((d - at).abs() < track * 1.05 &&
              progress.phase == Phase.running) {
            continue;
          }
          final p = metric.getTangentForOffset(d)!.position;
          final tp = _layout(
            label,
            archivo(
              size: track * 0.5,
              weight: 750,
              color: d < at ? _bg : _textSoft,
              height: 1,
            ),
            track * 2,
          );
          tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
        }

        if (progress.phase == Phase.running) {
          final p = metric.getTangentForOffset(at)!.position;
          canvas.drawCircle(p, track * 0.78, Paint()..color = _bg);
          if (look.ringToday) {
            canvas.drawCircle(
              p,
              track * 0.66,
              Paint()
                ..color = _today
                ..style = PaintingStyle.stroke
                ..strokeWidth = track * 0.1,
            );
          }
          canvas.drawCircle(p, track * 0.42, Paint()..color = _today);
        }
      },
    );
  }

  // ── Dial ─────────────────────────────────────────────────────────────────

  /// A ring of ticks around the headline figure.
  void _paintDial(Canvas canvas, Rect frame, double w) {
    final name = look.showName ? _name(w, frame.width) : null;
    final gap = w * 0.07;
    final head = name == null ? 0.0 : name.height + gap;
    final d = math.min(frame.width, frame.height - head);
    final top = frame.top + (frame.height - head - d) / 2;
    name?.paint(canvas, Offset(frame.center.dx - name.width / 2, top));

    final c = Offset(frame.center.dx, top + head + d / 2);
    final ticks = _isLife
        ? calendar.lifeOn(today).years
        : progress.totalDays <= 370
        ? progress.totalDays
        : 120;
    final done = progress.phase == Phase.finished
        ? ticks
        : (progress.fraction * ticks).floor();
    final outer = d / 2, inner = d / 2 * 0.8;
    final slot = 2 * math.pi * inner / ticks;
    final tick = Paint()..strokeWidth = math.min(slot * 0.5, w * 0.012);
    for (var i = 0; i < ticks; i++) {
      final dir = Offset.fromDirection(2 * math.pi * i / ticks - math.pi / 2);
      final now = i == done && progress.phase == Phase.running;
      if (now) continue;
      canvas.drawLine(
        c + dir * inner,
        c + dir * outer * 0.965,
        tick..color = i < done ? _marks : _ahead,
      );
    }
    if (progress.phase == Phase.running) {
      final dir = Offset.fromDirection(
        2 * math.pi * done / ticks - math.pi / 2,
      );
      canvas.drawLine(
        c + dir * inner * 0.97,
        c + dir * outer,
        Paint()
          ..color = _today
          ..strokeCap = StrokeCap.round
          ..strokeWidth = math.max(tick.strokeWidth, w * 0.013),
      );
      if (look.ringToday) {
        canvas.drawCircle(
          c + dir * inner * 0.9,
          w * 0.014,
          Paint()..color = _today,
        );
      }
    }

    final h = calendar.headlineOn(today);
    final figure = _figure(h.figure, inner * 1.36, inner * 0.62);
    final lines = [
      if (look.showCaption) h.unit,
      if (look.showPercent && progress.phase == Phase.running)
        '${progress.percent}%',
    ];
    final caption = lines.isEmpty
        ? null
        : _caption(lines.join('  ·  '), w, inner * 1.5);
    final figH = figure.height * figureHeight + _figureDrop(figure);
    final block = figH + (caption == null ? 0 : caption.height + w * 0.035);
    var y = c.dy - block / 2;
    _paintFigure(canvas, figure, Offset(c.dx - figure.width / 2, y));
    y += figH + w * 0.035;
    caption?.paint(canvas, Offset(c.dx - caption.width / 2, y));
  }

  // ── Number ───────────────────────────────────────────────────────────────

  /// Lays out figures as large as fits in the given width and visible height.
  TextPainter _figure(String text, double maxWidth, double maxHeight) {
    TextPainter at(double size) => TextPainter(
      text: TextSpan(
        text: text,
        style: figures(size, color: _text),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    final size = maxHeight / figureHeight;
    final tp = at(size);
    return tp.width <= maxWidth ? tp : at(size * maxWidth / tp.width);
  }

  /// Room the comma in "1,422" needs below the figures.
  double _figureDrop(TextPainter tp) =>
      tp.plainText.contains(',') ? tp.height * 0.13 : 0;

  /// Paints figures so that their visible top-left corner is at [at].
  void _paintFigure(Canvas canvas, TextPainter tp, Offset at) {
    final baseline = tp.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    tp.paint(canvas, at - Offset(0, baseline - tp.height * figureHeight));
  }

  /// One enormous figure over a strip of ticks, like a day block.
  void _paintNumber(Canvas canvas, Rect frame, double w) {
    final h = calendar.headlineOn(today);
    final name = look.showName ? _name(w, frame.width) : null;
    final figure = _figure(h.figure, frame.width, frame.height * 0.46);
    final figH = figure.height * figureHeight + _figureDrop(figure);
    final lines = [
      if (look.showCaption) h.unit,
      if (look.showPercent && progress.phase == Phase.running)
        '${progress.percent}%',
    ];
    final caption = lines.isEmpty
        ? null
        : _layout(
            lines.join('  ·  '),
            archivo(size: w * 0.052, weight: 550, color: _text, height: 1.2),
            frame.width,
          );
    final gap = w * 0.06;
    final strip = w * 0.05;
    final total =
        (name == null ? 0 : name.height + gap) +
        figH +
        gap +
        strip +
        (caption == null ? 0 : caption.height + gap * 0.8);

    var y = frame.top + (frame.height - total) / 2;
    if (name != null) {
      name.paint(canvas, Offset(frame.left, y));
      y += name.height + gap;
    }
    _paintFigure(canvas, figure, Offset(frame.left, y));
    y += figH + gap;
    if (caption != null) {
      caption.paint(canvas, Offset(frame.left, y));
      y += caption.height + gap * 0.8;
    }

    final n = progress.totalDays < 60 ? progress.totalDays : 60;
    final done = progress.phase == Phase.finished
        ? n
        : (progress.fraction * n).floor();
    final slot = frame.width / n;
    for (var i = 0; i < n; i++) {
      final now = i == done && progress.phase == Phase.running;
      final width = math.min(slot * 0.55, w * 0.02);
      final tall = now && look.ringToday ? strip * 1.5 : strip;
      canvas.drawRect(
        Rect.fromLTWH(
          frame.left + i * slot,
          y + (strip - tall) / 2,
          width,
          tall,
        ),
        Paint()
          ..color = now
              ? _today
              : i < done
              ? _marks
              : _ahead,
      );
    }
  }

  // ── Ruler ────────────────────────────────────────────────────────────────

  /// Ticks as (fraction, level 0–2, label).
  List<(double, int, String?)> get _rulerTicks {
    final p = progress;
    double at(DateTime d) => daysBetween(p.start, d) / p.totalDays;
    if (_isLife) {
      final years = calendar.lifeOn(today).years;
      return [
        for (var y = 0; y <= years; y++)
          (
            y / years,
            y % 10 == 0 ? 2 : (y % 5 == 0 ? 1 : 0),
            y % 10 == 0 ? '$y' : null,
          ),
      ];
    }
    if (p.totalDays <= 120) {
      final label = DateFormat('d MMM');
      final every = p.totalDays <= 70 ? 7 : 14;
      return [
        for (var d = 0; d <= p.totalDays; d++)
          (
            d / p.totalDays,
            d % every == 0 ? 2 : (d % 7 == 0 ? 1 : 0),
            d % every == 0 ? label.format(addDays(p.start, d)) : null,
          ),
      ];
    }
    final months = [
      for (
        var m = DateTime(p.start.year, p.start.month);
        !m.isAfter(p.end);
        m = DateTime(m.year, m.month + 1)
      )
        if (!m.isBefore(p.start)) m,
    ];
    if (p.totalDays <= 900) {
      final every = (months.length / 13).ceil();
      return [
        for (var d = 0; d <= p.totalDays; d += 7) (d / p.totalDays, 0, null),
        for (final (i, m) in months.indexed)
          (
            at(m),
            2,
            i % every == 0
                ? (m.month == 1 && months.length > 13
                      ? '${m.year}'
                      : DateFormat.MMM().format(m))
                : null,
          ),
      ];
    }
    return [
      for (final m in months)
        (
          at(m),
          m.month == 1 ? 2 : (m.month == 7 ? 1 : 0),
          m.month == 1 ? '${m.year}' : null,
        ),
    ];
  }

  /// A tape measure running down the edge of the screen.
  void _paintRuler(Canvas canvas, Rect area, double w) {
    // The end labels are centred on their ticks, so leave half a line.
    final frame = Rect.fromLTRB(
      area.left,
      area.top + w * 0.02,
      area.right,
      area.bottom - w * 0.02,
    );
    double yOf(double f) => frame.top + frame.height * f;
    final nowY = yOf(progress.fraction);
    final running = progress.phase == Phase.running;
    final line = Paint()..strokeWidth = w * 0.007;
    const lengths = [0.07, 0.10, 0.15];

    for (final (f, level, label) in _rulerTicks) {
      final y = yOf(f);
      canvas.drawLine(
        Offset(0, y),
        Offset(w * lengths[level], y),
        line
          ..color = y < nowY || !running && progress.fraction > 0
              ? _marks
              : _ahead,
      );
      if (label != null && !(running && (y - nowY).abs() < w * 0.045)) {
        final tp = _layout(
          label,
          archivo(size: w * 0.03, weight: 550, color: _textSoft, height: 1),
          w * 0.2,
        );
        tp.paint(canvas, Offset(w * 0.175, y - tp.height / 2));
      }
    }

    if (running) {
      canvas.drawLine(
        Offset(0, nowY),
        Offset(w * 0.3, nowY),
        Paint()
          ..color = _today
          ..strokeWidth = w * 0.012,
      );
      if (look.ringToday) {
        canvas.drawCircle(
          Offset(w * 0.3, nowY),
          w * 0.02,
          Paint()..color = _today,
        );
      }
    }

    // The reading sits beside the pointer, held inside the frame.
    final x = w * 0.37, room = frame.right - x;
    final h = calendar.headlineOn(today);
    final name = look.showName ? _name(w, room) : null;
    final figure = _figure(h.figure, room, w * 0.27);
    final figH = figure.height * figureHeight + _figureDrop(figure);
    final lines = [
      if (look.showCaption) h.unit,
      if (look.showPercent && running) '${progress.percent}%',
    ];
    final caption = lines.isEmpty
        ? null
        : _caption(lines.join('  ·  '), w, room);
    final gap = w * 0.035;
    final block =
        (name == null ? 0 : name.height + gap) +
        figH +
        (caption == null ? 0 : caption.height + gap);
    final head = name == null ? 0.0 : name.height + gap;
    var y = (nowY - head - figH / 2)
        .clamp(frame.top, math.max(frame.top, frame.bottom - block))
        .toDouble();
    if (name != null) {
      name.paint(canvas, Offset(x, y));
      y += head;
    }
    _paintFigure(canvas, figure, Offset(x, y));
    caption?.paint(canvas, Offset(x, y + figH + gap));
  }

  @override
  bool shouldRepaint(WallpaperPainter old) =>
      old.calendar != calendar || daysBetween(old.today, today) != 0;

  @override
  SemanticsBuilderCallback get semanticsBuilder =>
      (size) => [
        CustomPainterSemantics(
          rect: Offset.zero & size,
          properties: SemanticsProperties(
            label: '${calendar.titleOn(today)}. ${calendar.captionOn(today)}',
            textDirection: ui.TextDirection.ltr,
          ),
        ),
      ];
}
