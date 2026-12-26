import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/progress.dart';
import '../models/wall_calendar.dart';
import '../providers/calendars_model.dart';
import '../theme/app_theme.dart';
import '../widgets/actions.dart';
import '../widgets/day_maps.dart';
import '../widgets/paper.dart';
import '../widgets/wallpaper_view.dart';
import 'preview_screen.dart';

Future<void> openDetails(BuildContext context, WallCalendar calendar) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DetailsScreen(calendarId: calendar.id),
      ),
    );

/// A point along the way, and the day it falls on.
typedef Milestone = ({String label, DateTime date});

/// Quarter marks for a period; birthdays and round numbers for a life.
List<Milestone> milestonesOf(WallCalendar calendar, DateTime today) {
  final p = calendar.progressOn(today);
  if (calendar.type != CalendarType.life) {
    return [
      (label: 'Start', date: p.start),
      if (p.totalDays >= 8)
        for (final (share, label) in const [
          (0.25, 'A quarter'),
          (0.5, 'Halfway'),
          (0.75, 'Three quarters'),
        ])
          (label: label, date: addDays(p.start, (p.totalDays * share).ceil())),
      (label: 'Last day', date: p.end),
    ];
  }
  final life = calendar.lifeOn(today);
  final thousands = (life.daysLived ~/ 1000 + 1) * 1000;
  final decade = (life.age ~/ 10 + 1) * 10;
  return [
    (label: 'Turn ${life.age + 1}', date: life.birthday(life.age + 1)),
    (
      label: '${formatCount(thousands)} days old',
      date: addDays(life.birth, thousands),
    ),
    if (decade != life.age + 1)
      (label: 'Turn $decade', date: life.birthday(decade)),
  ]..sort((a, b) => a.date.compareTo(b.date));
}

class DetailsScreen extends StatelessWidget {
  const DetailsScreen({super.key, required this.calendarId});

  final String calendarId;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<CalendarsModel>();
    final calendar = model.byId(calendarId);
    // Deleted from here: the route is already on its way out.
    if (calendar == null) return const Scaffold();

    final today = model.today;
    final s = context.shades;
    final t = context.text;
    final p = calendar.progressOn(today);
    final h = calendar.headlineOn(today);
    final isLife = calendar.type == CalendarType.life;
    final life = isLife ? calendar.lifeOn(today) : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(calendar.titleOn(today)),
        actions: [
          IconButton(
            tooltip: 'Share',
            icon: const Icon(Icons.share_outlined),
            onPressed: () => shareCalendar(context, calendar),
          ),
          PopupMenuButton<String>(
            tooltip: 'More',
            onSelected: (choice) async {
              switch (choice) {
                case 'duplicate':
                  await model.duplicate(calendar);
                  if (context.mounted) {
                    showNote(context, 'Copied. The copy is under Calendars.');
                  }
                case 'delete':
                  final navigator = Navigator.of(context);
                  if (await deleteCalendars(context, {calendar.id})) {
                    navigator.pop();
                  }
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'duplicate', child: Text('Duplicate')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
      body: WallPage(
        children: [
          PaperSheet(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 104,
                  child: Semantics(
                    button: true,
                    label: 'See the wallpaper full screen',
                    child: GestureDetector(
                      onTap: () => openPreview(context, calendar),
                      child: WallpaperCrop(calendar: calendar, today: today),
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      BigFigure(h.figure, size: 92),
                      const SizedBox(height: 8),
                      Text(h.unit, style: t.titleMedium),
                      const SizedBox(height: 12),
                      Text(
                        calendar.periodOn(today),
                        style: t.bodyMedium!.copyWith(color: s.inkSoft),
                      ),
                      if (calendar.target.trim().isNotEmpty)
                        Text(
                          'Target: ${calendar.target.trim()}',
                          style: t.bodyMedium!.copyWith(color: s.inkSoft),
                        ),
                      if (model.isActive(calendar))
                        Text(
                          'On your ${model.active!.target.label.toLowerCase()}',
                          style: t.bodyMedium!.copyWith(color: s.inkSoft),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  style: onWallFilled(s),
                  onPressed: () => applyWallpaper(context, calendar),
                  child: Text(applyLabel, textAlign: TextAlign.center),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton(
                  style: onWallOutlined(s),
                  onPressed: () => openEditor(context, calendar),
                  child: const Text('Edit'),
                ),
              ),
            ],
          ),
          WallHeading(isLife ? 'Every week' : 'Every day'),
          PaperSheet(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (life != null) LifeMap(life: life) else DayMap(progress: p),
                const SizedBox(height: 16),
                Text(
                  life != null
                      ? '${formatCount(life.weeksLived)} of '
                            '${formatCount(life.totalWeeks)} weeks, one row per year of age'
                      : '${formatCount(p.elapsedDays)} of '
                            '${plural(p.totalDays, 'day')} gone (${p.percent}%)',
                  style: t.bodyMedium!.copyWith(color: s.inkSoft),
                ),
              ],
            ),
          ),
          WallHeading(isLife ? 'Coming up' : 'Along the way'),
          PaperSheet(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            child: Column(
              children: [
                for (final (i, m) in milestonesOf(calendar, today).indexed) ...[
                  if (i > 0) const SheetDivider(space: 0),
                  _MilestoneRow(milestone: m, today: today),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MilestoneRow extends StatelessWidget {
  const _MilestoneRow({required this.milestone, required this.today});

  final Milestone milestone;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final s = context.shades;
    final t = context.text;
    final away = daysBetween(today, milestone.date);
    final when = away == 0
        ? 'Today'
        : away > 0
        ? 'in ${plural(away, 'day')}'
        : '${plural(-away, 'day')} ago';
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    milestone.label,
                    style: t.titleMedium!.copyWith(
                      color: away < 0 ? s.inkSoft : s.ink,
                    ),
                  ),
                  Text(
                    DateFormat('EEE d MMM yyyy').format(milestone.date),
                    style: t.bodyMedium!.copyWith(color: s.inkSoft),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              when,
              style: t.titleSmall!.copyWith(
                color: away == 0
                    ? s.today
                    : away < 0
                    ? s.inkSoft
                    : s.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
