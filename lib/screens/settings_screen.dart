import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/progress.dart';
import '../providers/calendars_model.dart';
import '../providers/settings_model.dart';
import '../services/battery_service.dart';
import '../services/home_widget.dart';
import '../services/wallpaper_service.dart';
import '../theme/app_theme.dart';
import '../theme/wall_paint.dart';
import '../widgets/actions.dart';
import '../widgets/paper.dart';

const _repo = 'https://github.com/adityakhadsecode/goal-on-wall';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => WallPage(
    children: [
      const PageTitle('Settings'),
      const _You(),
      const WallHeading('Wall colour'),
      const _Paint(),
      if (WallpaperService.canSetWallpaper) ...[
        const WallHeading('Wallpaper'),
        const _Refresh(),
        const _AddWidget(),
      ],
      const WallHeading('About'),
      const _About(),
    ],
  );
}

class _You extends StatefulWidget {
  const _You();

  @override
  State<_You> createState() => _YouState();
}

class _YouState extends State<_You> {
  late final _name = TextEditingController(
    text: context.read<SettingsModel>().name,
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _setBirthday(DateTime? next) async {
    final settings = context.read<SettingsModel>();
    final calendars = context.read<CalendarsModel>();
    final old = settings.birthDate;
    await settings.setBirthDate(next);
    // Life calendars made from the old date follow a correction.
    if (old == null || next == null) return;
    try {
      await calendars.moveBirthday(old, next);
    } catch (_) {
      if (mounted) showNote(context, 'The wallpaper could not be redrawn.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsModel>();
    final birth = settings.birthDate;
    final s = context.shades;
    return PaperSheet(
      child: Column(
        children: [
          TextField(
            controller: _name,
            onChanged: settings.setName,
            maxLength: 30,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            style: context.text.bodyLarge,
            decoration: const InputDecoration(
              labelText: 'Your name',
              counterText: '',
            ),
          ),
          const SizedBox(height: 14),
          MergeSemantics(
            child: Semantics(
              button: true,
              child: InkWell(
                borderRadius: sheetRadius,
                onTap: () async {
                  final d = await pickBirthday(context, initial: birth);
                  if (d != null) await _setBirthday(d);
                },
                child: InputDecorator(
                  isEmpty: birth == null,
                  decoration: InputDecoration(
                    labelText: 'Your birthday',
                    suffixIcon: birth == null
                        ? Icon(Icons.calendar_today_outlined, color: s.inkSoft)
                        : IconButton(
                            tooltip: 'Remove birthday',
                            icon: Icon(Icons.close, color: s.inkSoft),
                            onPressed: () => _setBirthday(null),
                          ),
                  ),
                  child: birth == null
                      ? null
                      : Text(
                          DateFormat('d MMMM yyyy').format(birth),
                          style: context.text.bodyLarge,
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Paint extends StatelessWidget {
  const _Paint();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsModel>();
    final s = context.shades;
    final t = context.text;
    return PaperSheet(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final paint in WallPaint.values)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: settings.paint == paint,
                    label: paint.label,
                    excludeSemantics: true,
                    onTap: () => settings.setPaint(paint),
                    child: InkWell(
                      borderRadius: sheetRadius,
                      onTap: () => settings.setPaint(paint),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: paint.light.wall,
                                borderRadius: sheetRadius,
                              ),
                              child: settings.paint == paint
                                  ? Icon(Icons.check, color: paint.light.onWall)
                                  : null,
                            ),
                            const SizedBox(height: 8),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                paint.label,
                                textScaler: MediaQuery.textScalerOf(context)
                                    .clamp(maxScaleFactor: 1.15),
                                style: t.labelMedium!.copyWith(
                                  color: settings.paint == paint
                                      ? s.ink
                                      : s.inkSoft,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: ThemeMode.system,
                label: SegmentLabel('System'),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                label: SegmentLabel('Light'),
              ),
              ButtonSegment(value: ThemeMode.dark, label: SegmentLabel('Dark')),
            ],
            selected: {settings.appearance},
            onSelectionChanged: (v) => settings.setAppearance(v.first),
          ),
        ],
      ),
    );
  }
}

class _Refresh extends StatefulWidget {
  const _Refresh();

  @override
  State<_Refresh> createState() => _RefreshState();
}

class _RefreshState extends State<_Refresh> with WidgetsBindingObserver {
  bool? _unrestricted;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Coming back from the battery settings is a resume.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    final value = await BatteryService.isUnrestricted();
    if (mounted) setState(() => _unrestricted = value);
  }

  String _status(CalendarsModel model) {
    final at = model.appliedAt;
    if (model.active == null) return 'No wallpaper set yet';
    if (at == null) return 'Not drawn yet';
    final day = daysBetween(at, model.today) == 0
        ? 'today'
        : DateFormat('d MMMM').format(at);
    return 'Last drawn $day at ${TimeOfDay.fromDateTime(at).format(context)}';
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsModel>();
    final model = context.watch<CalendarsModel>();
    final s = context.shades;
    final t = context.text;
    final soft = t.bodyMedium!.copyWith(color: s.inkSoft);

    return PaperSheet(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          SwitchListTile(
            title: Text('Daily refresh', style: t.titleMedium),
            subtitle: Text(
              'Redraws the wallpaper shortly after midnight',
              style: soft,
            ),
            value: settings.dailyRefresh,
            onChanged: settings.setDailyRefresh,
          ),
          ListTile(
            title: Text('Redraw now', style: t.titleMedium),
            subtitle: Text(_status(model), style: soft),
            trailing: Icon(Icons.refresh, color: s.ink),
            enabled: model.active != null,
            onTap: () async {
              var ok = false;
              try {
                ok = await model.redraw();
              } catch (_) {}
              if (context.mounted) {
                showNote(
                  context,
                  ok
                      ? 'Your wallpaper shows today.'
                      : 'The wallpaper could not be redrawn.',
                );
              }
            },
          ),
          ListTile(
            title: Text('Battery use', style: t.titleMedium),
            subtitle: Text(switch (_unrestricted) {
              true => 'Unrestricted, so the refresh runs on time',
              false =>
                'Restricted. Allow background use or the refresh may be late.',
              null => 'Check that background use is allowed',
            }, style: soft),
            trailing: Icon(
              _unrestricted == true ? Icons.check : Icons.chevron_right,
              color: s.ink,
            ),
            onTap: () async {
              if (!await BatteryService.openSettings() && context.mounted) {
                showNote(
                  context,
                  'Open your phone’s settings and look for Battery under this app.',
                );
              }
            },
          ),
        ],
      ),
    );
  }
}

/// Offers the home-screen widget where the phone lets apps do that.
class _AddWidget extends StatefulWidget {
  const _AddWidget();

  @override
  State<_AddWidget> createState() => _AddWidgetState();
}

class _AddWidgetState extends State<_AddWidget> {
  bool _offered = false;

  @override
  void initState() {
    super.initState();
    HomeWidget.canAdd().then((v) {
      if (mounted) setState(() => _offered = v);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.shades;
    final t = context.text;
    final soft = t.bodyMedium!.copyWith(color: s.inkSoft);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const WallHeading('Home screen widget'),
        PaperSheet(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: _offered
              ? ListTile(
                  title: Text('Add the widget', style: t.titleMedium),
                  subtitle: Text(
                    'Shows the count from your Today page',
                    style: soft,
                  ),
                  trailing: Icon(Icons.add, color: s.ink),
                  onTap: () async {
                    if (!await HomeWidget.add() && context.mounted) {
                      showNote(
                        context,
                        'Hold an empty spot on your home screen to add it.',
                      );
                    }
                  },
                )
              : ListTile(
                  title: Text('Today’s page', style: t.titleMedium),
                  subtitle: Text(
                    'Hold an empty spot on your home screen, choose Widgets, '
                    'and look for Goal on Wall.',
                    style: soft,
                  ),
                ),
        ),
      ],
    );
  }
}

class _About extends StatefulWidget {
  const _About();

  @override
  State<_About> createState() => _AboutState();
}

class _AboutState extends State<_About> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform()
        .then((info) {
          if (mounted) setState(() => _version = info.version);
        })
        .catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final s = context.shades;
    return PaperSheet(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          ListTile(
            title: Text('Source code', style: t.titleMedium),
            subtitle: Text(
              'github.com/adityakhadsecode/goal-on-wall',
              style: t.bodyMedium!.copyWith(color: s.inkSoft),
            ),
            trailing: Icon(Icons.open_in_new, color: s.ink),
            onTap: () async {
              var ok = false;
              try {
                ok = await launchUrl(
                  Uri.parse(_repo),
                  mode: LaunchMode.externalApplication,
                );
              } catch (_) {}
              if (!ok && context.mounted) {
                showNote(context, 'No browser could open the page.');
              }
            },
          ),
          ListTile(
            title: Text('Licences', style: t.titleMedium),
            trailing: Icon(Icons.chevron_right, color: s.ink),
            onTap: () => showLicensePage(
              context: context,
              applicationName: 'Goal on Wall',
              applicationVersion: _version,
            ),
          ),
          if (_version.isNotEmpty)
            ListTile(
              title: Text('Version', style: t.titleMedium),
              trailing: Text(
                _version,
                style: t.bodyLarge!.copyWith(color: s.inkSoft),
              ),
            ),
        ],
      ),
    );
  }
}
