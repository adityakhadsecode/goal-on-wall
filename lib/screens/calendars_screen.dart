import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/progress.dart';
import '../models/wall_calendar.dart';
import '../providers/calendars_model.dart';
import '../theme/app_theme.dart';
import '../widgets/actions.dart';
import '../widgets/paper.dart';
import '../widgets/wallpaper_view.dart';
import 'details_screen.dart';

/// Every saved calendar, shown as the wallpaper it makes.
class CalendarsScreen extends StatefulWidget {
  const CalendarsScreen({super.key});

  @override
  State<CalendarsScreen> createState() => _CalendarsScreenState();
}

class _CalendarsScreenState extends State<CalendarsScreen> {
  final _search = TextEditingController();
  final Set<String> _picked = {};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggle(String id) => setState(
    () => _picked.contains(id) ? _picked.remove(id) : _picked.add(id),
  );

  @override
  Widget build(BuildContext context) {
    final model = context.watch<CalendarsModel>();
    final today = model.today;
    final s = context.shades;
    _picked.removeWhere((id) => model.byId(id) == null);

    final query = _search.text.trim().toLowerCase();
    final shown = [
      for (final c in model.calendars)
        if (query.isEmpty ||
            '${c.titleOn(today)} ${c.target} ${c.type.label}'
                .toLowerCase()
                .contains(query))
          c,
    ];

    return PopScope(
      canPop: _picked.isEmpty,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(_picked.clear);
      },
      child: WallPage(
        children: [
          if (_picked.isEmpty)
            const PageTitle('Calendars')
          else
            PageTitle(
              '${_picked.length} selected',
              trailing: Row(
                children: [
                  IconButton(
                    tooltip: 'Delete selected',
                    color: s.onWall,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      if (await deleteCalendars(context, {..._picked}) &&
                          mounted) {
                        setState(_picked.clear);
                      }
                    },
                  ),
                  IconButton(
                    tooltip: 'Clear selection',
                    color: s.onWall,
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(_picked.clear),
                  ),
                ],
              ),
            ),
          if (model.calendars.length > 4 || query.isNotEmpty) ...[
            _SearchField(controller: _search, onChanged: () => setState(() {})),
            const SizedBox(height: 20),
          ],
          if (model.calendars.isEmpty)
            _Empty()
          else if (shown.isEmpty)
            Text(
              'No calendar matches “${_search.text.trim()}”.',
              style: context.wallText.bodyLarge,
            )
          else
            LayoutBuilder(
              builder: (context, box) {
                const gap = 16.0;
                final columns = box.maxWidth > 460 ? 3 : 2;
                final width = (box.maxWidth - gap * (columns - 1)) / columns;
                return Wrap(
                  spacing: gap,
                  runSpacing: 24,
                  children: [
                    for (final c in shown)
                      SizedBox(
                        width: width,
                        child: _Tile(
                          key: ValueKey(c.id),
                          calendar: c,
                          today: today,
                          onScreen: model.isActive(c)
                              ? model.active!.target.label
                              : null,
                          selecting: _picked.isNotEmpty,
                          selected: _picked.contains(c.id),
                          onTap: () => _picked.isEmpty
                              ? openDetails(context, c)
                              : _toggle(c.id),
                          onLongPress: () => _toggle(c.id),
                        ),
                      ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final s = context.shades;
    return TextField(
      controller: controller,
      onChanged: (_) => onChanged(),
      textInputAction: TextInputAction.search,
      style: context.text.bodyLarge,
      decoration: InputDecoration(
        hintText: 'Search',
        filled: true,
        fillColor: s.sheet,
        prefixIcon: Icon(Icons.search, color: s.inkSoft),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                icon: Icon(Icons.close, color: s.inkSoft),
                onPressed: () {
                  controller.clear();
                  onChanged();
                },
              ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: sheetRadius,
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.calendar,
    required this.today,
    required this.onScreen,
    required this.selecting,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
  });

  final WallCalendar calendar;
  final DateTime today;

  /// The screen it is on now, if any.
  final String? onScreen;
  final bool selecting;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final s = context.shades;
    final t = context.wallText;
    final h = calendar.headlineOn(today);
    return Semantics(
      button: true,
      selected: selecting ? selected : null,
      label: [
        calendar.titleOn(today),
        '${h.figure} ${h.unit}',
        if (onScreen != null) 'on your $onScreen',
      ].join(', '),
      excludeSemantics: true,
      onTap: onTap,
      onLongPress: onLongPress,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPress: onLongPress,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Container(
                  foregroundDecoration: BoxDecoration(
                    borderRadius: const BorderRadius.all(Radius.circular(10)),
                    border: selected
                        ? Border.all(color: s.onWall, width: 4)
                        : Border.all(
                            color: s.onWall.withValues(alpha: 0.16),
                            width: 1,
                          ),
                  ),
                  child: WallpaperCrop(calendar: calendar, today: today),
                ),
                if (selecting)
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Icon(
                      selected ? Icons.check_circle : Icons.circle_outlined,
                      color: Color(calendar.look.text),
                      size: 26,
                    ),
                  ),
                if (onScreen != null)
                  Positioned(
                    left: 10,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: s.sheet,
                        borderRadius: sheetRadius,
                      ),
                      child: Text(
                        onScreen!,
                        textScaler: MediaQuery.textScalerOf(context)
                            .clamp(maxScaleFactor: 1.3),
                        style: context.text.labelSmall,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              calendar.titleOn(today),
              style: t.titleMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              '${h.figure} ${h.unit}',
              style: t.bodyMedium!.copyWith(color: s.onWallSoft),
            ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PaperSheet(
    padding: const EdgeInsets.all(22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Nothing hanging here yet', style: context.text.headlineSmall),
        const SizedBox(height: 8),
        Text(
          'Pick something to count and it becomes a wallpaper that moves '
          'on by one every day.',
          style: context.text.bodyLarge!.copyWith(
            color: context.shades.inkSoft,
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () => startNewCalendar(context),
          child: const Text('Make a calendar'),
        ),
      ],
    ),
  );
}

/// Calendars with a deadline, by the day it falls on.
Map<DateTime, List<WallCalendar>> deadlines(List<WallCalendar> calendars) {
  final out = <DateTime, List<WallCalendar>>{};
  for (final c in calendars) {
    if (c.type.isCountdown) (out[dateOnly(c.end)] ??= []).add(c);
  }
  return out;
}
