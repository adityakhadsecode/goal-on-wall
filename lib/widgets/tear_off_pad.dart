import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'paper.dart';

/// A tear-off calendar hanging on the wall. When a new day has begun since
/// [previousDay], yesterday's page tears away and drops to show today's.
class TearOffPad extends StatefulWidget {
  const TearOffPad({
    super.key,
    required this.today,
    required this.page,
    required this.pagesLeft,
    this.previousDay,
    this.onTorn,
    this.onTap,
  });

  final DateTime today;

  /// Builds the page for a given day.
  final Widget Function(BuildContext context, DateTime day) page;

  /// How thick the pad still is, 0.0 – 1.0.
  final double pagesLeft;
  final DateTime? previousDay;
  final VoidCallback? onTorn;
  final VoidCallback? onTap;

  @override
  State<TearOffPad> createState() => _TearOffPadState();
}

class _TearOffPadState extends State<TearOffPad>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fall = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 820),
  );
  final _overlay = OverlayPortalController();
  DateTime? _oldDay;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybeTear();
  }

  @override
  void didUpdateWidget(TearOffPad old) {
    super.didUpdateWidget(old);
    _maybeTear();
  }

  void _maybeTear() {
    if (_oldDay != null || widget.previousDay == null) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      widget.onTorn?.call();
      return;
    }
    _oldDay = widget.previousDay;
    _overlay.show();
    // Yesterday's page is given a moment to be recognised before it goes.
    Future<void>.delayed(const Duration(milliseconds: 550), () async {
      if (!mounted) return;
      await _fall.forward(from: 0).orCancel.catchError((_) {});
      if (!mounted) return;
      widget.onTorn?.call();
      _overlay.hide();
      setState(() => _oldDay = null);
      _fall.reset();
    });
  }

  @override
  void dispose() {
    _fall.dispose();
    super.dispose();
  }

  Widget _fallingPage(BuildContext context) {
    final day = _oldDay;
    if (day == null) return const SizedBox();
    return ExcludeSemantics(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _fall,
          builder: (context, child) {
            // Rips along the top from the right, then drops.
            final rip = Curves.easeOut.transform(
              (_fall.value / 0.35).clamp(0, 1),
            );
            final drop = Curves.easeIn.transform(
              ((_fall.value - 0.22) / 0.78).clamp(0, 1),
            );
            return Opacity(
              opacity: 1 - Curves.easeIn.transform(drop),
              child: Transform.translate(
                offset: Offset(-26 * drop, 420 * drop),
                child: Transform.rotate(
                  angle: (rip * 7 + drop * 10) * math.pi / 180,
                  alignment: Alignment.topLeft,
                  child: child,
                ),
              ),
            );
          },
          child: Material(
            color: context.shades.sheet,
            child: CustomPaint(
              foregroundPainter: _PerforationPainter(context.shades.rule),
              child: widget.page(context, day),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.shades;
    final edges = 1 + (widget.pagesLeft.clamp(0, 1) * 5).round();

    return Padding(
      padding: EdgeInsets.only(bottom: edges * 3.0),
      child: CustomPaint(
        painter: _EdgesPainter(edges: edges, sheet: s.sheet, line: s.inkSoft),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CustomPaint(
              size: const Size.fromHeight(30),
              painter: _BindingPainter(strip: bindingColor(s), wall: s.wall),
            ),
            // In an overlay, so the page falls in front of everything below.
            OverlayPortal.overlayChildLayoutBuilder(
              controller: _overlay,
              overlayChildBuilder: (context, place) => Align(
                alignment: Alignment.topLeft,
                child: Transform(
                  transform: place.childPaintTransform,
                  child: SizedBox.fromSize(
                    size: place.childSize,
                    child: _fallingPage(context),
                  ),
                ),
              ),
              child: Material(
                type: MaterialType.transparency,
                child: Ink(
                  color: s.sheet,
                  child: InkWell(
                    onTap: widget.onTap,
                    child: CustomPaint(
                      foregroundPainter: _PerforationPainter(s.rule),
                      child: SizedBox(
                        width: double.infinity,
                        child: widget.onTap == null
                            ? widget.page(context, widget.today)
                            : MergeSemantics(
                                child: widget.page(context, widget.today),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The pages still underneath, peeking out below the top one.
class _EdgesPainter extends CustomPainter {
  const _EdgesPainter({
    required this.edges,
    required this.sheet,
    required this.line,
  });

  final int edges;
  final Color sheet;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final pad = Offset(0, 14) & Size(size.width, size.height - 14 + edges * 3);
    canvas.drawRect(
      pad.shift(const Offset(0, 5)),
      Paint()
        ..color = const Color(0x40000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
    for (var i = edges; i >= 1; i--) {
      final inset = i * 1.5;
      final r = Rect.fromLTRB(
        inset,
        14,
        size.width - inset,
        size.height + i * 3,
      );
      canvas.drawRect(r, Paint()..color = Color.lerp(sheet, line, 0.07 * i)!);
      canvas.drawLine(
        r.bottomLeft,
        r.bottomRight,
        Paint()..color = line.withValues(alpha: 0.55),
      );
    }
  }

  @override
  bool shouldRepaint(_EdgesPainter old) =>
      old.edges != edges || old.sheet != sheet || old.line != line;
}

class _BindingPainter extends CustomPainter {
  const _BindingPainter({required this.strip, required this.wall});

  final Color strip;
  final Color wall;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Offset.zero & size,
        topLeft: const Radius.circular(6),
        topRight: const Radius.circular(6),
      ),
      Paint()..color = strip,
    );
    // Two punched holes with the wall showing through.
    for (final x in const [0.25, 0.75]) {
      canvas.drawCircle(
        Offset(size.width * x, size.height / 2),
        6.5,
        Paint()..color = wall,
      );
    }
  }

  @override
  bool shouldRepaint(_BindingPainter old) =>
      old.strip != strip || old.wall != wall;
}

/// The row of dashes the page tears along.
class _PerforationPainter extends CustomPainter {
  const _PerforationPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    for (var x = 4.0; x < size.width; x += 9) {
      canvas.drawLine(Offset(x, 5), Offset(x + 4, 5), paint);
    }
  }

  @override
  bool shouldRepaint(_PerforationPainter old) => old.color != color;
}
