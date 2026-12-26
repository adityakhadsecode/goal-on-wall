import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../models/wall_calendar.dart';
import '../painters/wallpaper_painter.dart';
import '../theme/type.dart';

/// Width over height of a typical phone.
const phoneAspect = 9 / 19.5;

/// A wallpaper drawn live, at whatever size it is given.
class WallpaperView extends StatelessWidget {
  const WallpaperView({super.key, required this.calendar, required this.today});

  final WallCalendar calendar;
  final DateTime today;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: WallpaperPainter(calendar: calendar, today: today),
      size: Size.infinite,
    ),
  );
}

/// The wallpaper as it will sit behind a lock screen: clock, date, and the
/// fingerprint spot, drawn faintly so the artwork stays the subject.
class LockScreenPreview extends StatelessWidget {
  const LockScreenPreview({
    super.key,
    required this.calendar,
    required this.today,
    this.showLockScreen = true,
    this.showFingerprint = true,
  });

  final WallCalendar calendar;
  final DateTime today;
  final bool showLockScreen;
  final bool showFingerprint;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      WallpaperView(calendar: calendar, today: today),
      if (showLockScreen)
        ExcludeSemantics(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _LockScreenPainter(
                today: today,
                fingerprint: showFingerprint,
                onDark:
                    Color(calendar.look.background).computeLuminance() < 0.35,
              ),
            ),
          ),
        ),
    ],
  );
}

class _LockScreenPainter extends CustomPainter {
  const _LockScreenPainter({
    required this.today,
    required this.onDark,
    required this.fingerprint,
  });

  final DateTime today;
  final bool onDark;
  final bool fingerprint;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final color = (onDark ? Colors.white : Colors.black).withValues(
      alpha: 0.62,
    );

    void text(String value, TextStyle style, double y) {
      final p = TextPainter(
        text: TextSpan(text: value, style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      p.paint(canvas, Offset((w - p.width) / 2, y));
      p.dispose();
    }

    text(
      DateFormat('EEE d MMM').format(today),
      archivo(size: w * 0.047, weight: 500, color: color),
      size.height * 0.085,
    );
    text(
      '9:41',
      archivo(size: w * 0.225, weight: 420, color: color, height: 1),
      size.height * 0.115,
    );
    if (!fingerprint) return;
    canvas.drawCircle(
      Offset(w / 2, size.height * 0.925),
      w * 0.055,
      Paint()
        ..color = color.withValues(alpha: 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.006,
    );
  }

  @override
  bool shouldRepaint(_LockScreenPainter old) =>
      old.today != today ||
      old.onDark != onDark ||
      old.fingerprint != fingerprint;
}

/// A thumbnail without the empty clock area at the top.
class WallpaperCrop extends StatelessWidget {
  const WallpaperCrop({super.key, required this.calendar, required this.today});

  final WallCalendar calendar;
  final DateTime today;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: const BorderRadius.all(Radius.circular(10)),
    child: AspectRatio(
      aspectRatio: 9 / 14.5,
      child: LayoutBuilder(
        builder: (context, box) => OverflowBox(
          alignment: calendar.look.clearOfClock
              ? const Alignment(0, 0.72)
              : Alignment.center,
          minHeight: box.maxWidth / phoneAspect,
          maxHeight: box.maxWidth / phoneAspect,
          child: WallpaperView(calendar: calendar, today: today),
        ),
      ),
    ),
  );
}
