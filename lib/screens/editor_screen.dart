import 'dart:math' as math;

import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/progress.dart';
import '../models/wall_calendar.dart';
import '../providers/calendars_model.dart';
import '../theme/app_theme.dart';
import '../theme/look_presets.dart';
import '../widgets/actions.dart';
import '../widgets/paper.dart';
import '../widgets/wallpaper_view.dart';
import 'preview_screen.dart';

/// Makes or changes one calendar, with the wallpaper always in view.
class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key, required this.calendar, this.isNew = false});

  final WallCalendar calendar;
  final bool isNew;

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  late WallCalendar _draft = widget.calendar;
  late final _name = TextEditingController(text: widget.calendar.name);
  late final _target = TextEditingController(text: widget.calendar.target);

  bool get _changed => _draft != widget.calendar;

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    super.dispose();
  }

  void _edit(WallCalendar next) => setState(() => _draft = next);
  void _editLook(WallpaperLook look) => _edit(_draft.copyWith(look: look));

  String get _title {
    final verb = widget.isNew ? 'New' : 'Edit';
    return switch (_draft.type) {
      CalendarType.life => '$verb life calendar',
      CalendarType.year => '$verb year calendar',
      CalendarType.goal => '$verb goal',
      CalendarType.productLaunch => '$verb launch',
      CalendarType.fitnessGoal => '$verb training goal',
    };
  }

  Future<void> _save() async {
    final model = context.read<CalendarsModel>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final wasActive = model.isActive(_draft);
    var redrawn = false;
    try {
      redrawn = await model.save(_draft);
    } catch (_) {
      // The calendar itself is saved by now; only the redraw failed, which
      // the message below covers.
    }
    navigator.pop();
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            redrawn
                ? 'Saved, and your wallpaper is redrawn.'
                : wasActive
                ? 'Saved. The wallpaper on your phone still shows the old version.'
                : 'Saved under Calendars.',
          ),
        ),
      );
  }

  Future<void> _apply() async {
    final navigator = Navigator.of(context);
    if (await applyWallpaper(context, _draft)) navigator.pop();
  }

  Future<void> _preview() async {
    FocusScope.of(context).unfocus();
    final navigator = Navigator.of(context);
    if (await openPreview(context, _draft) == true) navigator.pop();
  }

  Future<void> _confirmDiscard() async {
    final navigator = Navigator.of(context);
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          widget.isNew ? 'Leave without saving?' : 'Discard changes?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(widget.isNew ? 'Leave' : 'Discard'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep editing'),
          ),
        ],
      ),
    );
    if (discard == true) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final today = context.watch<CalendarsModel>().today;
    final wide = MediaQuery.sizeOf(context).width >= 760;

    final preview = _PhonePreview(
      calendar: _draft,
      today: today,
      onTap: _preview,
    );
    final panel = _Panel(
      details: _DetailsTab(
        draft: _draft,
        today: today,
        name: _name,
        target: _target,
        onChanged: _edit,
      ),
      style: _StyleTab(draft: _draft, today: today, onChanged: _edit),
      colour: _ColourTab(look: _draft.look, onChanged: _editLook),
      layout: _LayoutTab(look: _draft.look, onChanged: _editLook),
      onSave: widget.isNew || _changed ? _save : null,
      onApply: _apply,
    );

    return PopScope(
      canPop: !_changed,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _confirmDiscard();
      },
      child: DefaultTabController(
        length: 4,
        child: Scaffold(
          appBar: AppBar(
            title: Text(_title),
            leading: IconButton(
              tooltip: 'Close',
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.maybePop(context),
            ),
            actions: [
              IconButton(
                tooltip: 'Full-screen preview',
                icon: const Icon(Icons.fullscreen),
                onPressed: _preview,
              ),
            ],
          ),
          body: wide
              ? Row(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: preview,
                      ),
                    ),
                    SizedBox(width: 440, child: panel),
                  ],
                )
              : LayoutBuilder(
                  builder: (context, box) {
                    // With the keyboard up the fields get all the room.
                    final showPreview = box.maxHeight > 420;
                    final panelHeight = showPreview
                        ? (box.maxHeight * 0.54).clamp(330.0, 440.0)
                        : box.maxHeight;
                    return Column(
                      children: [
                        if (showPreview)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                              child: preview,
                            ),
                          ),
                        SizedBox(height: panelHeight, child: panel),
                      ],
                    );
                  },
                ),
        ),
      ),
    );
  }
}

class _PhonePreview extends StatelessWidget {
  const _PhonePreview({
    required this.calendar,
    required this.today,
    required this.onTap,
  });

  final WallCalendar calendar;
  final DateTime today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Center(
    child: AspectRatio(
      aspectRatio: phoneAspect,
      child: Semantics(
        button: true,
        label: 'Wallpaper preview. Opens full screen.',
        child: GestureDetector(
          onTap: onTap,
          child: LayoutBuilder(
            builder: (context, box) {
              final radius = BorderRadius.circular(box.maxWidth * 0.11);
              return DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  boxShadow: paperShadow,
                ),
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(borderRadius: radius),
                  foregroundDecoration: BoxDecoration(
                    borderRadius: radius,
                    border: Border.all(
                      color: const Color(0xFF111111),
                      width: box.maxWidth * 0.022,
                    ),
                  ),
                  child: LockScreenPreview(calendar: calendar, today: today),
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
}

/// The paper drawer with the controls.
class _Panel extends StatelessWidget {
  const _Panel({
    required this.details,
    required this.style,
    required this.colour,
    required this.layout,
    required this.onSave,
    required this.onApply,
  });

  final Widget details;
  final Widget style;
  final Widget colour;
  final Widget layout;
  final VoidCallback? onSave;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final s = context.shades;
    final t = context.text;
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.25;
    return Material(
      color: s.sheet,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            TabBar(
              // Four words fit side by side until the text gets large.
              isScrollable: large,
              tabAlignment: large ? TabAlignment.start : null,
              labelColor: s.ink,
              unselectedLabelColor: s.inkSoft,
              labelStyle: t.titleSmall,
              unselectedLabelStyle: t.titleSmall,
              labelPadding: EdgeInsets.symmetric(horizontal: large ? 14 : 4),
              indicatorColor: s.ink,
              indicatorSize: TabBarIndicatorSize.label,
              indicatorWeight: 3,
              dividerColor: s.rule,
              tabs: const [
                Tab(text: 'Details'),
                Tab(text: 'Style'),
                Tab(text: 'Colour'),
                Tab(text: 'Layout'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  for (final tab in [details, style, colour, layout])
                    SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                      child: tab,
                    ),
                ],
              ),
            ),
            Divider(height: 1, color: s.rule),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: OutlinedButton(
                      onPressed: onSave,
                      child: const Text('Save'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: FilledButton(
                      onPressed: onApply,
                      child: Text(applyLabel, textAlign: TextAlign.center),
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

// ── Details ─────────────────────────────────────────────────────────────────

class _DetailsTab extends StatelessWidget {
  const _DetailsTab({
    required this.draft,
    required this.today,
    required this.name,
    required this.target,
    required this.onChanged,
  });

  final WallCalendar draft;
  final DateTime today;
  final TextEditingController name;
  final TextEditingController target;
  final ValueChanged<WallCalendar> onChanged;

  static const _spans = [
    (30, '30 days'),
    (90, '90 days'),
    (180, '180 days'),
    (365, 'A year'),
  ];

  @override
  Widget build(BuildContext context) {
    final s = context.shades;
    final t = context.text;
    final soft = t.bodyMedium!.copyWith(color: s.inkSoft);

    final (label, hint) = switch (draft.type) {
      CalendarType.goal => ('What is the goal?', 'Finish the novel'),
      CalendarType.productLaunch => ('What are you launching?', 'Version 1.0'),
      CalendarType.fitnessGoal => (
        'What are you training for?',
        'City marathon',
      ),
      CalendarType.year => ('Name (optional)', '${today.year}'),
      CalendarType.life => ('Name (optional)', CalendarType.life.fallbackName),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: name,
          maxLength: 40,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          onChanged: (v) => onChanged(draft.copyWith(name: v.trim())),
          style: t.bodyLarge,
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            counterText: '',
          ),
        ),
        if (draft.type == CalendarType.fitnessGoal) ...[
          const SizedBox(height: 14),
          TextField(
            controller: target,
            maxLength: 40,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            onChanged: (v) => onChanged(draft.copyWith(target: v.trim())),
            style: t.bodyLarge,
            decoration: const InputDecoration(
              labelText: 'Target (optional)',
              hintText: 'Under 4 hours',
              counterText: '',
            ),
          ),
        ],
        const SizedBox(height: 16),
        if (draft.type.isCountdown) ...[
          Row(
            children: [
              Expanded(
                child: _DateField(
                  label: 'First day',
                  date: draft.start,
                  onTap: () => _pickStart(context),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DateField(
                  label: 'Last day',
                  date: draft.end,
                  onTap: () => _pickEnd(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final (days, label) in _spans)
                ChoiceChip(
                  label: Text(label),
                  showCheckmark: false,
                  selected: daysBetween(draft.start, draft.end) == days,
                  onSelected: (_) => onChanged(
                    draft.copyWith(end: addDays(draft.start, days)),
                  ),
                  labelStyle: t.labelMedium!.copyWith(
                    color: daysBetween(draft.start, draft.end) == days
                        ? s.sheet
                        : s.ink,
                  ),
                  selectedColor: s.ink,
                  backgroundColor: s.sheet,
                  side: BorderSide(color: s.inkSoft.withValues(alpha: 0.55)),
                  shape: const RoundedRectangleBorder(
                    borderRadius: sheetRadius,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${plural(draft.progressOn(today).totalDays, 'day')} in all, '
            'counting the first and the last',
            style: soft,
          ),
        ] else if (draft.type == CalendarType.life) ...[
          _DateField(
            label: 'Birthday',
            date: draft.start,
            onTap: () async {
              final d = await pickBirthday(context, initial: draft.start);
              if (d != null) onChanged(draft.copyWith(start: d));
            },
          ),
          const SizedBox(height: 10),
          Text('One mark per week, one row per year of age.', style: soft),
        ] else
          Text(
            'Follows the calendar and starts over every 1 January.',
            style: soft,
          ),
      ],
    );
  }

  Future<void> _pickStart(BuildContext context) async {
    final d = await showDatePicker(
      context: context,
      helpText: 'First day',
      initialDate: draft.start,
      firstDate: DateTime(math.min(today.year - 20, draft.start.year)),
      lastDate: DateTime(math.max(today.year + 30, draft.start.year), 12, 31),
    );
    if (d == null) return;
    // Moving the start past the end takes the whole period along.
    final length = daysBetween(draft.start, draft.end);
    onChanged(
      draft.copyWith(
        start: d,
        end: draft.end.isAfter(d) ? draft.end : addDays(d, length),
      ),
    );
  }

  Future<void> _pickEnd(BuildContext context) async {
    final first = addDays(draft.start, 1);
    final d = await showDatePicker(
      context: context,
      helpText: 'Last day',
      initialDate: draft.end.isBefore(first) ? first : draft.end,
      firstDate: first,
      lastDate: DateTime(math.max(today.year + 50, draft.end.year), 12, 31),
    );
    if (d != null) onChanged(draft.copyWith(end: d));
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.date,
    required this.onTap,
  });

  final String label;
  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: InkWell(
        borderRadius: sheetRadius,
        onTap: onTap,
        child: InputDecorator(
          decoration: InputDecoration(labelText: label),
          child: Text(
            DateFormat('d MMM yyyy').format(date),
            style: context.text.bodyLarge,
          ),
        ),
      ),
    ),
  );
}

// ── Style ───────────────────────────────────────────────────────────────────

class _StyleTab extends StatelessWidget {
  const _StyleTab({
    required this.draft,
    required this.today,
    required this.onChanged,
  });

  final WallCalendar draft;
  final DateTime today;
  final ValueChanged<WallCalendar> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = context.shades;
    final t = context.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: [
              for (final style in WallpaperStyle.values)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Semantics(
                    button: true,
                    selected: draft.style == style,
                    label: style.label,
                    excludeSemantics: true,
                    onTap: () => onChanged(draft.copyWith(style: style)),
                    child: GestureDetector(
                      onTap: () => onChanged(draft.copyWith(style: style)),
                      child: Column(
                        children: [
                          Container(
                            width: 84,
                            foregroundDecoration: BoxDecoration(
                              borderRadius: const BorderRadius.all(
                                Radius.circular(10),
                              ),
                              border: draft.style == style
                                  ? Border.all(color: s.ink, width: 3.5)
                                  : Border.all(color: s.rule),
                            ),
                            child: WallpaperCrop(
                              calendar: draft.copyWith(
                                style: style,
                                look: draft.look.copyWith(
                                  showName: false,
                                  showCaption: false,
                                ),
                              ),
                              today: today,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            style.label,
                            style: t.labelMedium!.copyWith(
                              color: draft.style == style ? s.ink : s.inkSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (draft.type == CalendarType.year &&
            draft.style == WallpaperStyle.dots) ...[
          const SizedBox(height: 20),
          Text('Group days by', style: t.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<YearLayout>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: YearLayout.days,
                label: SegmentLabel('Nothing'),
              ),
              ButtonSegment(
                value: YearLayout.months,
                label: SegmentLabel('Month'),
              ),
              ButtonSegment(
                value: YearLayout.quarters,
                label: SegmentLabel('Quarter'),
              ),
            ],
            selected: {draft.yearLayout},
            onSelectionChanged: (v) =>
                onChanged(draft.copyWith(yearLayout: v.first)),
          ),
        ],
      ],
    );
  }
}

// ── Colour ──────────────────────────────────────────────────────────────────

enum _Role {
  background('Background'),
  marks('Marks'),
  today('Today'),
  text('Text');

  const _Role(this.label);
  final String label;

  int of(WallpaperLook l) => switch (this) {
    background => l.background,
    marks => l.marks,
    today => l.today,
    text => l.text,
  };

  WallpaperLook set(WallpaperLook l, int c) => switch (this) {
    background => l.copyWith(background: c),
    marks => l.copyWith(marks: c),
    today => l.copyWith(today: c),
    text => l.copyWith(text: c),
  };
}

class _ColourTab extends StatefulWidget {
  const _ColourTab({required this.look, required this.onChanged});

  final WallpaperLook look;
  final ValueChanged<WallpaperLook> onChanged;

  @override
  State<_ColourTab> createState() => _ColourTabState();
}

class _ColourTabState extends State<_ColourTab> {
  var _role = _Role.background;

  /// The parts that would all but vanish against the background.
  List<String> get _faint {
    final l = widget.look;
    final bg = Color(l.background);
    return [
      if (contrast(Color(l.marks), bg) < 2) 'marks',
      if (contrast(Color(l.today), bg) < 1.8) 'today',
      if ((l.showName || l.showCaption) && contrast(Color(l.text), bg) < 3)
        'text',
    ];
  }

  @override
  Widget build(BuildContext context) {
    final s = context.shades;
    final t = context.text;
    final look = widget.look;
    final faint = _faint;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: [
              for (final p in lookPresets)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: _PresetCard(
                    preset: p,
                    selected: p.matches(look),
                    onTap: () => widget.onChanged(p.applyTo(look)),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text('Or colour one part', style: t.titleSmall),
        const SizedBox(height: 8),
        SegmentedButton<_Role>(
          showSelectedIcon: false,
          segments: [
            for (final r in _Role.values)
              ButtonSegment(value: r, label: SegmentLabel(r.label)),
          ],
          selected: {_role},
          onSelectionChanged: (v) => setState(() => _role = v.first),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, box) {
            const columns = 6;
            final size = math.min(box.maxWidth / columns, 56.0);
            return Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                for (final (i, c) in swatches.indexed)
                  Semantics(
                    button: true,
                    selected: _role.of(look) == c,
                    label: swatchNames[i],
                    child: InkResponse(
                      radius: size / 2,
                      onTap: () => widget.onChanged(_role.set(look, c)),
                      child: SizedBox(
                        width: size,
                        height: 48,
                        child: Center(
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: Color(c),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: s.inkSoft.withValues(alpha: 0.5),
                              ),
                            ),
                            child: _role.of(look) == c
                                ? Icon(
                                    Icons.check,
                                    size: 20,
                                    color: Color(c).computeLuminance() > 0.35
                                        ? Colors.black
                                        : Colors.white,
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        if (faint.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            'Hard to see on this background: ${faint.join(', ')}.',
            style: t.bodyMedium,
          ),
        ],
      ],
    );
  }
}

class _PresetCard extends StatelessWidget {
  const _PresetCard({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final LookPreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.shades;
    return Semantics(
      button: true,
      selected: selected,
      label: '${preset.name} colours',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: Color(preset.background),
                borderRadius: const BorderRadius.all(Radius.circular(10)),
              ),
              foregroundDecoration: BoxDecoration(
                borderRadius: const BorderRadius.all(Radius.circular(10)),
                border: selected
                    ? Border.all(color: s.ink, width: 3.5)
                    : Border.all(color: s.rule),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final (c, r) in [
                    (Color(preset.marks), 9.0),
                    (Color(preset.today), 13.0),
                    (Color(preset.marks).withValues(alpha: 0.25), 9.0),
                  ])
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2.5),
                      width: r,
                      height: r,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              preset.name,
              style: context.text.labelMedium!.copyWith(
                color: selected ? s.ink : s.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Layout ──────────────────────────────────────────────────────────────────

class _LayoutTab extends StatelessWidget {
  const _LayoutTab({required this.look, required this.onChanged});

  final WallpaperLook look;
  final ValueChanged<WallpaperLook> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final soft = t.bodyMedium!.copyWith(color: context.shades.inkSoft);

    Widget row(
      String title,
      String? note,
      bool value,
      WallpaperLook Function(bool) change, {
      bool enabled = true,
    }) => SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: t.titleMedium),
      subtitle: note == null ? null : Text(note, style: soft),
      value: value,
      onChanged: enabled ? (v) => onChanged(change(v)) : null,
    );

    return Column(
      children: [
        row(
          'Keep clear of the clock',
          'Leaves the top third empty',
          look.clearOfClock,
          (v) => look.copyWith(clearOfClock: v),
        ),
        row('Name', null, look.showName, (v) => look.copyWith(showName: v)),
        row(
          'Days left',
          null,
          look.showCaption,
          (v) => look.copyWith(showCaption: v),
        ),
        row(
          'Percentage',
          look.showCaption ? null : 'Shown beside the days left',
          look.showPercent && look.showCaption,
          (v) => look.copyWith(showPercent: v),
          enabled: look.showCaption,
        ),
        row(
          'Ring around today',
          null,
          look.ringToday,
          (v) => look.copyWith(ringToday: v),
        ),
      ],
    );
  }
}
