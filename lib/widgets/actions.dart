import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/progress.dart';
import '../models/wall_calendar.dart';
import '../providers/calendars_model.dart';
import '../providers/settings_model.dart';
import '../screens/editor_screen.dart';
import '../services/calendar_store.dart';
import '../services/wallpaper_service.dart';
import '../theme/app_theme.dart';
import '../theme/look_presets.dart';

/// The things a calendar can have done to it, shared by every screen.

String get applyLabel =>
    WallpaperService.canSetWallpaper ? 'Set as wallpaper' : 'Save image';

/// The whole screen in physical pixels, upright. Off the phone, a common
/// phone resolution instead of the shape of a browser window.
Size wallpaperPixels(BuildContext context) {
  if (kIsWeb) return const Size(1080, 2340);
  final s = View.of(context).display.size;
  return Size(s.shortestSide, s.longestSide);
}

void showNote(BuildContext context, String message, {SnackBarAction? action}) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        action: action,
        // Snack bars with an action otherwise stay until dismissed.
        persist: false,
        duration: Duration(seconds: action == null ? 4 : 7),
      ),
    );
}

/// Asks which screen, then sets the wallpaper and saves the calendar.
/// Returns whether that happened.
Future<bool> applyWallpaper(BuildContext context, WallCalendar calendar) async {
  if (!WallpaperService.canSetWallpaper) {
    await shareCalendar(context, calendar);
    return false;
  }
  final target = await showModalBottomSheet<ScreenTarget>(
    context: context,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Text(
                'Where should it go?',
                style: context.text.titleLarge,
              ),
            ),
            for (final (t, icon) in const [
              (ScreenTarget.lock, Icons.lock_outline),
              (ScreenTarget.home, Icons.home_outlined),
              (ScreenTarget.both, Icons.smartphone_outlined),
            ])
              ListTile(
                leading: Icon(icon, color: context.shades.ink),
                title: Text(t.label, style: context.text.titleMedium),
                shape: const RoundedRectangleBorder(borderRadius: sheetRadius),
                onTap: () => Navigator.pop(context, t),
              ),
          ],
        ),
      ),
    ),
  );
  if (target == null || !context.mounted) return false;

  final calendars = context.read<CalendarsModel>();
  final refreshes = context.read<SettingsModel>().dailyRefresh;
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context, rootNavigator: true);
  final pixels = wallpaperPixels(context);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: Center(child: CircularProgressIndicator()),
    ),
  );
  String note;
  var done = false;
  try {
    await calendars.putOnScreen(calendar, target, pixels);
    done = true;
    note = refreshes
        ? '${target.label} set. It moves on by itself every day.'
        : '${target.label} set. Daily refresh is off, so it stays on today’s date.';
  } catch (_) {
    note =
        'The wallpaper could not be set. Try again, or share the image and '
        'set it from your gallery.';
  } finally {
    navigator.pop();
  }
  messenger
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(note)));
  return done;
}

Future<void> shareCalendar(BuildContext context, WallCalendar calendar) async {
  final today = context.read<CalendarsModel>().today;
  final messenger = ScaffoldMessenger.of(context);
  try {
    final png = await WallpaperService.render(
      calendar: calendar,
      today: today,
      size: wallpaperPixels(context),
    );
    await WallpaperService.share(png, text: calendar.shareTextOn(today));
  } catch (_) {
    messenger.showSnackBar(
      const SnackBar(content: Text('The image could not be shared.')),
    );
  }
}

/// Deletes with a way back. Asks first when a wallpaper in use is involved,
/// or more than one calendar.
Future<bool> deleteCalendars(BuildContext context, Set<String> ids) async {
  final model = context.read<CalendarsModel>();
  final messenger = ScaffoldMessenger.of(context);
  final inUse = ids.contains(model.active?.calendarId);
  if (inUse || ids.length > 1) {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          ids.length == 1
              ? 'Delete this calendar?'
              : 'Delete ${ids.length} calendars?',
        ),
        content: inUse
            ? Text(
                '${ids.length == 1 ? 'It' : 'One of them'} is your wallpaper '
                'now. The picture stays on your screen but stops updating.',
              )
            : null,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (sure != true) return false;
  }
  final removal = await model.remove(ids);
  final n = removal.items.length;
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(n == 1 ? 'Calendar deleted.' : '$n calendars deleted.'),
        persist: false,
        duration: const Duration(seconds: 7),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => model.undo(removal),
        ),
      ),
    );
  return true;
}

Future<DateTime?> pickBirthday(BuildContext context, {DateTime? initial}) {
  final now = context.read<CalendarsModel>().today;
  return showDatePicker(
    context: context,
    helpText: 'When were you born?',
    initialDate: initial ?? DateTime(now.year - 25, now.month, 1),
    firstDate: DateTime(now.year - 120),
    lastDate: now,
    initialDatePickerMode: initial == null
        ? DatePickerMode.year
        : DatePickerMode.day,
  );
}

/// A calendar that has not been saved yet, with sensible defaults.
/// Returns null when a life calendar is asked for but no birthday given.
Future<WallCalendar?> draftCalendar(
  BuildContext context,
  CalendarType type,
) async {
  final settings = context.read<SettingsModel>();
  final today = context.read<CalendarsModel>().today;
  var start = today;
  if (type == CalendarType.life) {
    var birth = settings.birthDate;
    if (birth == null) {
      birth = await pickBirthday(context);
      if (birth == null) return null;
      await settings.setBirthDate(birth);
    }
    start = birth;
  }
  return WallCalendar(
    id: CalendarStore.newId(),
    type: type,
    start: start,
    end: addDays(today, 90),
    look: presetFor(settings.paint).applyTo(const WallpaperLook()),
  );
}

Future<void> createCalendar(BuildContext context, CalendarType type) async {
  final draft = await draftCalendar(context, type);
  if (draft == null || !context.mounted) return;
  await openEditor(context, draft, isNew: true);
}

Future<void> openEditor(
  BuildContext context,
  WallCalendar calendar, {
  bool isNew = false,
}) {
  // A message still showing would cover the editor's buttons.
  ScaffoldMessenger.of(context).clearSnackBars();
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => EditorScreen(calendar: calendar, isNew: isNew),
    ),
  );
}

const _typeBlurbs = {
  CalendarType.goal: (
    'Goal',
    'Anything with a start and an end date',
    Icons.flag_outlined,
  ),
  CalendarType.productLaunch: (
    'Launch',
    'Days until you ship',
    Icons.rocket_launch_outlined,
  ),
  CalendarType.fitnessGoal: (
    'Training',
    'Race day or a target to hit',
    Icons.directions_run,
  ),
  CalendarType.year: (
    'This year',
    'Starts over every 1 January',
    Icons.calendar_today_outlined,
  ),
  CalendarType.life: (
    'My life',
    'Every week, from your birthday on',
    Icons.grid_on_outlined,
  ),
};

/// The sheet behind the + button.
Future<void> startNewCalendar(BuildContext context) async {
  final type = await showModalBottomSheet<CalendarType>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        12,
        0,
        12,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Text(
              'What are you counting?',
              style: context.text.titleLarge,
            ),
          ),
          for (final MapEntry(key: type, value: (title, blurb, icon))
              in _typeBlurbs.entries)
            ListTile(
              leading: Icon(icon, color: context.shades.ink),
              title: Text(title, style: context.text.titleMedium),
              subtitle: Text(
                blurb,
                style: context.text.bodyMedium!.copyWith(
                  color: context.shades.inkSoft,
                ),
              ),
              shape: const RoundedRectangleBorder(borderRadius: sheetRadius),
              onTap: () => Navigator.pop(context, type),
            ),
        ],
      ),
    ),
  );
  if (type != null && context.mounted) await createCalendar(context, type);
}
