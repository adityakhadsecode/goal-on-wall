import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/progress.dart';
import '../providers/calendars_model.dart';
import '../providers/settings_model.dart';
import '../services/background_task.dart';
import '../services/wallpaper_service.dart';
import '../theme/app_theme.dart';
import '../widgets/actions.dart';
import 'calendars_screen.dart';
import 'settings_screen.dart';
import 'time_screen.dart';
import 'today_screen.dart';

/// The four tabs, the + button between them, and the clock that moves the app
/// on to the next day.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  var _tab = 0;
  Timer? _midnight;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _armMidnight();
    WidgetsBinding.instance.addPostFrameCallback((_) => _catchUp());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnight?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    _armMidnight();
    _catchUp();
  }

  void _armMidnight() {
    _midnight?.cancel();
    final now = DateTime.now();
    final next = addDays(dateOnly(now), 1);
    _midnight = Timer(next.difference(now) + const Duration(seconds: 1), () {
      _armMidnight();
      _catchUp();
    });
  }

  /// Opening the app is also a chance to redraw a wallpaper the phone's
  /// battery saver kept on an old date.
  Future<void> _catchUp() async {
    if (!mounted) return;
    final model = context.read<CalendarsModel>();
    await model.tick();
    if (!mounted ||
        !WallpaperService.canSetWallpaper ||
        !context.read<SettingsModel>().dailyRefresh) {
      return;
    }
    try {
      if (await DailyRefresh.run()) await model.tick();
    } catch (e) {
      debugPrint('Catch-up refresh failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.shades;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayFor(s),
      child: PopScope(
        canPop: _tab == 0,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) setState(() => _tab = 0);
        },
        child: Scaffold(
          body: IndexedStack(
            index: _tab,
            children: [
              for (final (i, screen) in const [
                TodayScreen(),
                CalendarsScreen(),
                TimeScreen(),
                SettingsScreen(),
              ].indexed)
                TickerMode(enabled: i == _tab, child: screen),
            ],
          ),
          bottomNavigationBar: _Bar(
            tab: _tab,
            onTab: (i) => setState(() => _tab = i),
            onNew: () => startNewCalendar(context),
          ),
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.tab, required this.onTab, required this.onNew});

  final int tab;
  final ValueChanged<int> onTab;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    final s = context.shades;

    Widget item(int i, String label, IconData icon, IconData active) {
      final on = tab == i;
      final color = on ? s.ink : s.inkSoft;
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          label: label,
          excludeSemantics: true,
          onTap: () => onTab(i),
          child: InkWell(
            onTap: () => onTab(i),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(on ? active : icon, color: color, size: 24),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  textScaler: MediaQuery.textScalerOf(context)
                      .clamp(maxScaleFactor: 1.2),
                  style: context.text.labelSmall!.copyWith(color: color),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Material(
      color: s.sheet,
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SizedBox(
              height: 66,
              child: Row(
                children: [
                  item(0, 'Today', Icons.today_outlined, Icons.today),
                  item(
                    1,
                    'Calendars',
                    Icons.dashboard_outlined,
                    Icons.dashboard,
                  ),
                  Expanded(
                    child: Center(
                      child: IconButton.filled(
                        tooltip: 'New calendar',
                        onPressed: onNew,
                        style: IconButton.styleFrom(
                          backgroundColor: s.ink,
                          foregroundColor: s.sheet,
                          fixedSize: const Size(52, 48),
                          shape: const RoundedRectangleBorder(
                            borderRadius: sheetRadius,
                          ),
                        ),
                        icon: const Icon(Icons.add, size: 26),
                      ),
                    ),
                  ),
                  item(
                    2,
                    'Year & life',
                    Icons.grid_view_outlined,
                    Icons.grid_view_sharp,
                  ),
                  item(3, 'Settings', Icons.settings_outlined, Icons.settings),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
