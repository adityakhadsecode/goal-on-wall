import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/wall_calendar.dart';
import '../providers/calendars_model.dart';
import '../theme/app_theme.dart';
import '../widgets/actions.dart';
import '../widgets/wallpaper_view.dart';

Future<bool?> openPreview(BuildContext context, WallCalendar calendar) =>
    Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => PreviewScreen(calendar: calendar),
      ),
    );

/// The wallpaper filling the screen, with a stand-in clock that a tap hides.
/// Pops with true once it has been set as the wallpaper.
class PreviewScreen extends StatefulWidget {
  const PreviewScreen({super.key, required this.calendar});

  final WallCalendar calendar;

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  var _dressed = true;

  @override
  Widget build(BuildContext context) {
    final s = context.shades;
    final today = context.watch<CalendarsModel>().today;
    final background = Color(widget.calendar.look.background);
    final onDark = background.computeLuminance() < 0.35;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: onDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: background,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: AspectRatio(
                // Fills a phone; stays phone-shaped in a wide window.
                aspectRatio:
                    MediaQuery.sizeOf(context).width >
                        MediaQuery.sizeOf(context).height * 0.7
                    ? phoneAspect
                    : MediaQuery.sizeOf(context).aspectRatio,
                child: Semantics(
                  label: 'Wallpaper preview. Tap to show or hide the clock.',
                  child: GestureDetector(
                    onTap: () => setState(() => _dressed = !_dressed),
                    child: LockScreenPreview(
                      calendar: widget.calendar,
                      today: today,
                      showLockScreen: _dressed,
                      // The button sits where the sensor would.
                      showFingerprint: false,
                    ),
                  ),
                ),
              ),
            ),
            if (_dressed)
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: s.sheet,
                            foregroundColor: s.ink,
                          ),
                          tooltip: 'Close preview',
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                      const Spacer(),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: s.sheet,
                          foregroundColor: s.ink,
                        ),
                        onPressed: () async {
                          final navigator = Navigator.of(context);
                          if (await applyWallpaper(context, widget.calendar)) {
                            navigator.pop(true);
                          }
                        },
                        child: Text(applyLabel),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
