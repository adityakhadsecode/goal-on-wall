import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/progress.dart';
import '../models/wall_calendar.dart';
import '../providers/calendars_model.dart';
import '../providers/settings_model.dart';
import '../services/wallpaper_service.dart';
import '../theme/app_theme.dart';
import '../widgets/actions.dart';
import '../widgets/day_maps.dart';
import '../widgets/paper.dart';
import '../widgets/tear_off_pad.dart';
import 'details_screen.dart';

/// The front page: today's sheet for the calendar on the phone, and what else
/// is coming up.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  /// Soonest deadline first, then what is already over, then lives and years.
  static List<WallCalendar> upNext(
    List<WallCalendar> calendars,
    DateTime today,
  ) {
    (int, int) rank(WallCalendar c) {
      if (!c.type.isCountdown) return (2, 0);
      final p = c.progressOn(today);
      return p.phase == Phase.finished
          ? (1, p.daysSinceEnd)
          : (0, daysBetween(today, p.end));
    }

    return [...calendars]..sort((a, b) {
      final x = rank(a), y = rank(b);
      return x.$1 != y.$1 ? x.$1 - y.$1 : x.$2 - y.$2;
    });
  }

  String _greeting(String name) {
    final hour = DateTime.now().hour;
    final part = hour < 5
        ? 'Good night'
        : hour < 12
        ? 'Good morning'
        : hour < 18
        ? 'Good afternoon'
        : 'Good evening';
    return name.isEmpty ? part : '$part, $name';
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<CalendarsModel>();
    final settings = context.watch<SettingsModel>();
    final today = model.today;
    final ordered = upNext(model.calendars, today);

    // Nothing on the phone yet: show the nearest saved calendar, or the
    // current year, so there is always a real sheet on the wall.
    final onPhone = model.activeCalendar;
    final hero =
        onPhone ??
        ordered.firstOrNull ??
        WallCalendar(id: '', type: CalendarType.year, start: today, end: today);
    final others = [
      for (final c in ordered)
        if (c.id != hero.id) c,
    ];
    final p = hero.progressOn(today);

    return WallPage(
      children: [
        PageTitle(_greeting(settings.name)),
        TearOffPad(
          today: today,
          previousDay: model.previousDay,
          onTorn: model.sheetTorn,
          pagesLeft: 1 - p.fraction,
          onTap: hero.id.isEmpty ? null : () => openDetails(context, hero),
          page: (context, day) => _DayPage(calendar: hero, day: day),
        ),
        const SizedBox(height: 18),
        if (onPhone != null)
          _OnPhone(calendar: onPhone)
        else
          FilledButton.icon(
            style: onWallFilled(context.shades),
            onPressed: () => hero.id.isEmpty
                ? createCalendar(context, CalendarType.year)
                : applyWallpaper(context, hero),
            icon: const Icon(Icons.wallpaper),
            label: Text(
              WallpaperService.canSetWallpaper
                  ? 'Put this on your lock screen'
                  : 'Make this a wallpaper',
            ),
          ),
        if (others.isNotEmpty) ...[
          const WallHeading('Also on your wall'),
          for (final c in others.take(5)) ...[
            _CalendarStrip(calendar: c, today: today),
            const SizedBox(height: 10),
          ],
        ],
        if (!model.calendars.any((c) => c.type.isCountdown)) ...[
          const WallHeading('Count down to something'),
          _FirstCountdown(),
        ],
      ],
    );
  }
}

/// One page of the pad.
class _DayPage extends StatelessWidget {
  const _DayPage({required this.calendar, required this.day});

  final WallCalendar calendar;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final s = context.shades;
    final t = context.text;
    final p = calendar.progressOn(day);
    final h = calendar.headlineOn(day);
    final onTheDay = h.figure == '0';

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            DateFormat('EEEE d MMMM').format(day),
            style: t.titleMedium!.copyWith(color: s.today),
          ),
          const SizedBox(height: 26),
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BigFigure(onTheDay ? 'Today' : h.figure, size: 196),
                const SizedBox(height: 14),
                Text(onTheDay ? 'is the day' : h.unit, style: t.headlineSmall),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text(calendar.titleOn(day), style: t.titleMedium),
          const SizedBox(height: 2),
          Text(
            [
              if (calendar.target.trim().isNotEmpty) calendar.target.trim(),
              calendar.periodOn(day),
            ].join('  ·  '),
            style: t.bodyMedium!.copyWith(color: s.inkSoft),
          ),
          const SizedBox(height: 14),
          ProgressRule(progress: p),
        ],
      ),
    );
  }
}

/// How the calendar on the phone is doing.
class _OnPhone extends StatelessWidget {
  const _OnPhone({required this.calendar});

  final WallCalendar calendar;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<CalendarsModel>();
    final settings = context.watch<SettingsModel>();
    final s = context.shades;
    final t = context.wallText;
    final at = model.appliedAt;
    final fresh = at != null && daysBetween(at, model.today) == 0;
    final where = model.active!.target.label.toLowerCase();

    final status = at == null
        ? 'On your $where'
        : fresh
        ? 'On your $where, drawn today at '
              '${TimeOfDay.fromDateTime(at).format(context)}'
        : 'On your $where, last drawn ${DateFormat('d MMMM').format(at)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(status, style: t.bodyMedium),
        if (!settings.dailyRefresh)
          Text(
            'Daily refresh is off, so it will not move on by itself.',
            style: t.bodyMedium!.copyWith(color: s.onWallSoft),
          ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: fresh || !WallpaperService.canSetWallpaper
                  ? FilledButton(
                      style: onWallFilled(s),
                      onPressed: () => openEditor(context, calendar),
                      child: const Text('Edit'),
                    )
                  : FilledButton(
                      style: onWallFilled(s),
                      onPressed: () async {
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
                      child: const Text('Redraw now'),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                style: onWallOutlined(s),
                onPressed: () => shareCalendar(context, calendar),
                child: const Text('Share'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Another calendar, as a narrow strip of paper.
class _CalendarStrip extends StatelessWidget {
  const _CalendarStrip({required this.calendar, required this.today});

  final WallCalendar calendar;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final h = calendar.headlineOn(today);
    final t = context.text;
    return MergeSemantics(
      child: PaperSheet(
        onTap: () => openDetails(context, calendar),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          children: [
            SizedBox(width: 78, child: BigFigure(h.figure, size: 46)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    calendar.titleOn(today),
                    style: t.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    h.unit,
                    style: t.bodyMedium!.copyWith(
                      color: context.shades.inkSoft,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FirstCountdown extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PaperSheet(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Column(
      children: [
        for (final (type, title, icon) in const [
          (CalendarType.goal, 'A goal with a deadline', Icons.flag_outlined),
          (
            CalendarType.productLaunch,
            'A launch',
            Icons.rocket_launch_outlined,
          ),
          (
            CalendarType.fitnessGoal,
            'A race or training plan',
            Icons.directions_run,
          ),
        ])
          ListTile(
            leading: Icon(icon, color: context.shades.ink),
            title: Text(title, style: context.text.titleMedium),
            trailing: Icon(Icons.add, color: context.shades.ink),
            onTap: () => createCalendar(context, type),
          ),
      ],
    ),
  );
}
