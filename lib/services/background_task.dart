import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import '../models/progress.dart';
import 'calendar_store.dart';
import 'user_prefs.dart';
import 'wallpaper_service.dart';

// WorkManager finds the entry point by library path and function name, and
// phones updated from older versions still have work queued under these names.
// Renaming any of them, or moving this file, strands that work.
const refreshWallpaperTask = 'refreshWallpaper';
const _periodicName = 'daily-wallpaper-refresh';
const _tag = 'gow-refresh';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, _) async {
    if (task != refreshWallpaperTask) return true;
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();
    try {
      if (!await UserPrefs.getDailyRefresh()) return true;
      await DailyRefresh.run();
      await DailyRefresh.scheduleMidnight();
      return true;
    } catch (e) {
      debugPrint('Wallpaper refresh failed: $e');
      return false; // WorkManager retries with backoff.
    }
  });
}

/// Keeps the wallpaper on today's date.
///
/// Two jobs overlap on purpose. A one-off fires just after midnight and
/// queues the next one. A periodic job every few hours picks up the days when
/// the phone was off or the one-off was dropped. Whichever comes second finds
/// the work already done and stops.
class DailyRefresh {
  /// Redraws and sets the active wallpaper if that has not happened today.
  /// Returns whether it did anything.
  static Future<bool> run({bool force = false, DateTime? now}) async {
    final at = now ?? DateTime.now();
    final active = await CalendarStore.loadActive();
    if (active == null) return false;

    final last = await CalendarStore.loadAppliedAt();
    if (!force && last != null && daysBetween(last, at) == 0) return false;

    final calendars = await CalendarStore.loadCalendars();
    final i = calendars.indexWhere((c) => c.id == active.calendarId);
    if (i < 0) return false;

    final png = await WallpaperService.render(
      calendar: calendars[i],
      today: at,
      size: Size(active.width, active.height),
    );
    await WallpaperService.setWallpaper(png, active.target);
    await CalendarStore.saveAppliedAt(at);
    return true;
  }

  static Future<void> start() async {
    if (!WallpaperService.canSetWallpaper) return;
    await Workmanager().registerPeriodicTask(
      _periodicName,
      refreshWallpaperTask,
      frequency: const Duration(hours: 6),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
      tag: _tag,
    );
    await scheduleMidnight();
  }

  static Future<void> stop() async {
    if (!WallpaperService.canSetWallpaper) return;
    await Workmanager().cancelByUniqueName(_periodicName);
    await Workmanager().cancelByTag(_tag);
  }

  static Future<void> scheduleMidnight({DateTime? now}) async {
    final from = now ?? DateTime.now();
    final next = addDays(dateOnly(from), 1);
    // Named after its day, so scheduling again from inside a running job
    // never replaces, and so cancels, that job.
    await Workmanager().registerOneOffTask(
      '$_tag-${next.year}-${next.month}-${next.day}',
      refreshWallpaperTask,
      initialDelay: next.difference(from) + const Duration(seconds: 20),
      existingWorkPolicy: ExistingWorkPolicy.replace,
      tag: _tag,
    );
  }
}
