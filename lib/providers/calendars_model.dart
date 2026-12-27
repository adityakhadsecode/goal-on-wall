import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../models/progress.dart';
import '../models/wall_calendar.dart';
import '../services/background_task.dart';
import '../services/calendar_store.dart';
import '../services/user_prefs.dart';
import '../services/wallpaper_service.dart';

/// Calendars taken out by [CalendarsModel.remove], with enough to undo it.
class Removal {
  const Removal(this.items, this.active, this.appliedAt);
  final List<(int, WallCalendar)> items;
  final ActiveWallpaper? active;
  final DateTime? appliedAt;
}

/// The saved calendars, the one on the phone, and today's date.
class CalendarsModel extends ChangeNotifier {
  CalendarsModel({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    _today = dateOnly(_clock());
  }

  final DateTime Function() _clock;
  late DateTime _today;
  DateTime? _previousDay;
  List<WallCalendar> _calendars = [];
  ActiveWallpaper? _active;
  DateTime? _appliedAt;

  DateTime get today => _today;

  /// The day the app was last open, while its sheet still has to be torn off.
  DateTime? get previousDay => _previousDay;

  List<WallCalendar> get calendars => List.unmodifiable(_calendars);
  ActiveWallpaper? get active => _active;
  WallCalendar? get activeCalendar =>
      _active == null ? null : byId(_active!.calendarId);

  /// Soonest deadline first, then what is already over, then lives and years.
  List<WallCalendar> get upNext {
    (int, int) rank(WallCalendar c) {
      if (!c.type.isCountdown) return (2, 0);
      final p = c.progressOn(_today);
      return p.phase == Phase.finished
          ? (1, p.daysSinceEnd)
          : (0, daysBetween(_today, p.end));
    }

    return [..._calendars]..sort((a, b) {
      final x = rank(a), y = rank(b);
      return x.$1 != y.$1 ? x.$1 - y.$1 : x.$2 - y.$2;
    });
  }

  /// The calendar on the front page and the home-screen widget: the one on
  /// the phone, else the nearest saved one, else the current year, so there
  /// is always a real sheet on the wall. Its id is empty when it is not saved.
  WallCalendar get front =>
      activeCalendar ??
      upNext.firstOrNull ??
      WallCalendar(id: '', type: CalendarType.year, start: _today, end: _today);

  /// When the wallpaper was last drawn.
  DateTime? get appliedAt => _appliedAt;

  WallCalendar? byId(String id) {
    for (final c in _calendars) {
      if (c.id == id) return c;
    }
    return null;
  }

  bool isActive(WallCalendar c) => _active?.calendarId == c.id;

  Future<void> load() async {
    _calendars = await CalendarStore.loadCalendars();
    _active = await CalendarStore.loadActive();
    _appliedAt = await CalendarStore.loadAppliedAt();
    final last = await UserPrefs.getLastOpened();
    if (last != null && last.isBefore(_today)) _previousDay = last;
    await UserPrefs.saveLastOpened(_today);
    notifyListeners();
  }

  /// Moves on to the current day. Called at midnight and when the app comes
  /// back to the front.
  Future<void> tick() async {
    final now = dateOnly(_clock());
    if (now != _today) {
      if (now.isAfter(_today)) _previousDay = _today;
      _today = now;
      notifyListeners();
      await UserPrefs.saveLastOpened(now);
    }
    final applied = await CalendarStore.loadAppliedAt();
    if (applied != _appliedAt) {
      _appliedAt = applied;
      notifyListeners();
    }
  }

  void sheetTorn() => _previousDay = null;

  /// Adds the calendar, or replaces the one with the same id. If it is the one
  /// on the phone, the wallpaper is redrawn too; returns whether it was.
  Future<bool> save(WallCalendar calendar) async {
    final i = _calendars.indexWhere((c) => c.id == calendar.id);
    if (i < 0) {
      _calendars.insert(0, calendar);
    } else {
      _calendars[i] = calendar;
    }
    notifyListeners();
    await CalendarStore.saveCalendars(_calendars);
    if (!isActive(calendar)) return false;
    return redraw();
  }

  /// Redraws the active wallpaper right away.
  Future<bool> redraw() async {
    if (_active == null || !WallpaperService.canSetWallpaper) return false;
    final done = await DailyRefresh.run(force: true, now: _clock());
    _appliedAt = await CalendarStore.loadAppliedAt();
    notifyListeners();
    return done;
  }

  Future<void> putOnScreen(
    WallCalendar calendar,
    ScreenTarget target,
    Size pixels,
  ) async {
    final now = _clock();
    final png = await WallpaperService.render(
      calendar: calendar,
      today: now,
      size: pixels,
    );
    await WallpaperService.setWallpaper(png, target);

    _active = ActiveWallpaper(
      calendarId: calendar.id,
      target: target,
      width: pixels.width,
      height: pixels.height,
    );
    _appliedAt = now;
    await CalendarStore.saveActive(_active);
    await CalendarStore.saveAppliedAt(now);

    final i = _calendars.indexWhere((c) => c.id == calendar.id);
    if (i < 0) {
      _calendars.insert(0, calendar);
    } else {
      _calendars[i] = calendar;
    }
    notifyListeners();
    await CalendarStore.saveCalendars(_calendars);
  }

  Future<Removal> remove(Set<String> ids) async {
    final removal = Removal(
      [
        for (final (i, c) in _calendars.indexed)
          if (ids.contains(c.id)) (i, c),
      ],
      _active != null && ids.contains(_active!.calendarId) ? _active : null,
      _appliedAt,
    );
    _calendars = [
      for (final c in _calendars)
        if (!ids.contains(c.id)) c,
    ];
    // Without this the daily refresh would keep drawing a deleted calendar.
    if (removal.active != null) {
      _active = null;
      _appliedAt = null;
      await CalendarStore.saveActive(null);
    }
    notifyListeners();
    await CalendarStore.saveCalendars(_calendars);
    return removal;
  }

  Future<void> undo(Removal removal) async {
    for (final (i, c) in removal.items) {
      _calendars.insert(i.clamp(0, _calendars.length), c);
    }
    if (removal.active != null && _active == null) {
      _active = removal.active;
      _appliedAt = removal.appliedAt;
      await CalendarStore.saveActive(_active);
      if (_appliedAt != null) await CalendarStore.saveAppliedAt(_appliedAt!);
    }
    notifyListeners();
    await CalendarStore.saveCalendars(_calendars);
  }

  /// Gives life calendars that start on [from] the birthday [to].
  Future<void> moveBirthday(DateTime from, DateTime to) async {
    bool follows(WallCalendar c) =>
        c.type == CalendarType.life && daysBetween(c.start, from) == 0;
    final onPhone = activeCalendar;
    final redrawAfter = onPhone != null && follows(onPhone);
    _calendars = [
      for (final c in _calendars) follows(c) ? c.copyWith(start: to) : c,
    ];
    notifyListeners();
    await CalendarStore.saveCalendars(_calendars);
    if (redrawAfter) await redraw();
  }

  /// Adds calendars from a backup after the ones already here, and returns how
  /// many were new. Nothing is replaced: one that was changed since the backup
  /// was made comes back next to the changed one.
  Future<int> restore(List<WallCalendar> backup) async {
    final ids = {for (final c in _calendars) c.id};
    final added = [
      for (final c in backup)
        if (!_calendars.any(c.sameContent))
          ids.add(c.id) ? c : c.copyWith(id: CalendarStore.newId()),
    ];
    if (added.isEmpty) return 0;
    _calendars = [..._calendars, ...added];
    notifyListeners();
    await CalendarStore.saveCalendars(_calendars);
    return added.length;
  }

  Future<void> duplicate(WallCalendar c) async {
    final i = _calendars.indexWhere((x) => x.id == c.id);
    final copy = c.copyWith(
      id: CalendarStore.newId(),
      name: '${c.name.trim().isEmpty ? c.titleOn(_today) : c.name.trim()} copy',
    );
    _calendars.insert(i + 1, copy);
    notifyListeners();
    await CalendarStore.saveCalendars(_calendars);
  }
}
