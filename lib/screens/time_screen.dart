import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/progress.dart';
import '../models/wall_calendar.dart';
import '../providers/calendars_model.dart';
import '../providers/settings_model.dart';
import '../theme/app_theme.dart';
import '../widgets/actions.dart';
import '../widgets/day_maps.dart';
import '../widgets/paper.dart';
import 'calendars_screen.dart';

/// The year by day and a life by week.
class TimeScreen extends StatefulWidget {
  const TimeScreen({super.key});

  @override
  State<TimeScreen> createState() => _TimeScreenState();
}

class _TimeScreenState extends State<TimeScreen> {
  var _life = false;

  @override
  Widget build(BuildContext context) {
    final s = context.shades;
    return WallPage(
      children: [
        Row(
          children: [
            for (final (life, label) in const [(false, 'Year'), (true, 'Life')])
              Semantics(
                button: true,
                selected: _life == life,
                child: InkWell(
                  borderRadius: sheetRadius,
                  onTap: () => setState(() => _life = life),
                  child: Padding(
                    padding: const EdgeInsets.only(
                      right: 22,
                      bottom: 6,
                      top: 4,
                    ),
                    child: Text(
                      label,
                      style: context.wallText.headlineLarge!.copyWith(
                        color: _life == life ? s.onWall : s.onWallSoft,
                        decoration: _life == life
                            ? TextDecoration.underline
                            : null,
                        decorationColor: s.onWall,
                        decorationThickness: 1.6,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (_life) const _LifeView() else const _YearView(),
      ],
    );
  }
}

class _YearView extends StatefulWidget {
  const _YearView();

  @override
  State<_YearView> createState() => _YearViewState();
}

class _YearViewState extends State<_YearView> {
  DateTime? _selected;

  void _select(DateTime d) => setState(() => _selected = d);

  void _moveYear(int by) {
    final today = context.read<CalendarsModel>().today;
    final year = (_selected ?? today).year + by;
    _select(year == today.year ? today : DateTime(year));
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<CalendarsModel>();
    final today = model.today;
    final selected = _selected ?? today;
    final year = selected.year;
    final due = deadlines(model.calendars);
    final s = context.shades;
    final t = context.text;
    final p = Progress(
      start: DateTime(year),
      end: DateTime(year, 12, 31),
      today: today,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PaperSheet(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text('$year', style: t.headlineSmall)),
                  IconButton(
                    tooltip: '${year - 1}',
                    icon: Icon(Icons.chevron_left, color: s.ink),
                    onPressed: () => _moveYear(-1),
                  ),
                  IconButton(
                    tooltip: '${year + 1}',
                    icon: Icon(Icons.chevron_right, color: s.ink),
                    onPressed: () => _moveYear(1),
                  ),
                ],
              ),
              Text(switch (p.phase) {
                Phase.running =>
                  '${plural(p.elapsedDays, 'day')} gone, ${formatCount(p.daysLeft)} left',
                Phase.upcoming =>
                  'Starts in ${plural(p.daysUntilStart, 'day')}',
                Phase.finished => 'Over',
              }, style: t.bodyMedium!.copyWith(color: s.inkSoft)),
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, box) {
                  const gap = 16.0;
                  final columns = box.maxWidth > 440 ? 4 : 3;
                  final width = (box.maxWidth - gap * (columns - 1)) / columns;
                  return Wrap(
                    spacing: gap,
                    runSpacing: 10,
                    children: [
                      for (var m = 1; m <= 12; m++)
                        SizedBox(
                          width: width,
                          child: MonthMap(
                            month: DateTime(year, m),
                            today: today,
                            selected: selected,
                            marked: due.keys.toSet(),
                            onSelect: _select,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _DayNote(
          day: selected,
          today: today,
          due: due[selected] ?? const [],
          onMove: (by) => _select(addDays(selected, by)),
        ),
        const SizedBox(height: 16),
        OutlinedButton(
          style: onWallOutlined(s),
          onPressed: () => createCalendar(context, CalendarType.year),
          child: const Text('Make a year wallpaper'),
        ),
      ],
    );
  }
}

/// What there is to know about the day picked on the map.
class _DayNote extends StatelessWidget {
  const _DayNote({
    required this.day,
    required this.today,
    required this.due,
    required this.onMove,
  });

  final DateTime day;
  final DateTime today;
  final List<WallCalendar> due;
  final ValueChanged<int> onMove;

  @override
  Widget build(BuildContext context) {
    final s = context.shades;
    final t = context.text;
    final away = daysBetween(today, day);
    return PaperSheet(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 12),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Day before',
            icon: Icon(Icons.chevron_left, color: s.ink),
            onPressed: () => onMove(-1),
          ),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Column(
                children: [
                  Text(
                    DateFormat('EEEE d MMMM').format(day),
                    textAlign: TextAlign.center,
                    style: t.titleMedium!.copyWith(
                      color: away == 0 ? s.today : s.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      away == 0
                          ? 'Today'
                          : away > 0
                          ? 'In ${plural(away, 'day')}'
                          : '${plural(-away, 'day')} ago',
                      for (final c in due) 'Last day of ${c.titleOn(today)}',
                    ].join('  ·  '),
                    textAlign: TextAlign.center,
                    style: t.bodyMedium!.copyWith(color: s.inkSoft),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Day after',
            icon: Icon(Icons.chevron_right, color: s.ink),
            onPressed: () => onMove(1),
          ),
        ],
      ),
    );
  }
}

class _LifeView extends StatelessWidget {
  const _LifeView();

  @override
  Widget build(BuildContext context) {
    final birth = context.watch<SettingsModel>().birthDate;
    final today = context.watch<CalendarsModel>().today;
    final s = context.shades;
    final t = context.text;

    if (birth == null) {
      return PaperSheet(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('A life in weeks', style: t.headlineSmall),
            const SizedBox(height: 8),
            Text(
              'Add your birthday to see every week so far and the ones ahead. '
              'It stays on this phone.',
              style: t.bodyLarge!.copyWith(color: s.inkSoft),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () async {
                final settings = context.read<SettingsModel>();
                final d = await pickBirthday(context);
                if (d != null) await settings.setBirthDate(d);
              },
              child: const Text('Add your birthday'),
            ),
          ],
        ),
      );
    }

    final life = LifeWeeks(birth: birth, today: today);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PaperSheet(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BigFigure(formatCount(life.weeksLived), size: 92),
              const SizedBox(height: 8),
              Text('weeks lived', style: t.titleMedium),
              const SizedBox(height: 2),
              Text(
                '${plural(life.daysLived, 'day')}, week ${life.weekOfYear + 1} of '
                'being ${life.age}',
                style: t.bodyMedium!.copyWith(color: s.inkSoft),
              ),
              const SizedBox(height: 20),
              LifeMap(life: life),
              const SizedBox(height: 14),
              Text(
                'One row per year of age, drawn to ${life.years}.',
                style: t.bodyMedium!.copyWith(color: s.inkSoft),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton(
          style: onWallOutlined(s),
          onPressed: () => createCalendar(context, CalendarType.life),
          child: const Text('Make a life wallpaper'),
        ),
      ],
    );
  }
}
