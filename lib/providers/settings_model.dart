import 'package:material_ui/material_ui.dart';

import '../services/background_task.dart';
import '../services/backup.dart';
import '../services/user_prefs.dart';
import '../theme/wall_paint.dart';

class SettingsModel extends ChangeNotifier {
  WallPaint _paint = WallPaint.forest;
  ThemeMode _appearance = ThemeMode.system;
  String _name = '';
  DateTime? _birthDate;
  bool _dailyRefresh = true;

  WallPaint get paint => _paint;
  ThemeMode get appearance => _appearance;
  String get name => _name;
  DateTime? get birthDate => _birthDate;
  bool get dailyRefresh => _dailyRefresh;

  Future<void> load() async {
    _paint = WallPaint.named(await UserPrefs.getPaint());
    _appearance =
        ThemeMode.values.asNameMap()[await UserPrefs.getAppearance()] ??
        ThemeMode.system;
    _name = await UserPrefs.getUserName();
    _birthDate = await UserPrefs.getBirthDate();
    _dailyRefresh = await UserPrefs.getDailyRefresh();
    notifyListeners();
  }

  Future<void> setPaint(WallPaint paint) {
    _paint = paint;
    notifyListeners();
    return UserPrefs.savePaint(paint.label);
  }

  Future<void> setAppearance(ThemeMode mode) {
    _appearance = mode;
    notifyListeners();
    return UserPrefs.saveAppearance(mode.name);
  }

  Future<void> setName(String name) {
    _name = name.trim();
    notifyListeners();
    return UserPrefs.saveUserName(_name);
  }

  Future<void> setBirthDate(DateTime? date) {
    _birthDate = date;
    notifyListeners();
    return UserPrefs.saveBirthDate(date);
  }

  Future<void> setDailyRefresh(bool on) async {
    _dailyRefresh = on;
    notifyListeners();
    await UserPrefs.saveDailyRefresh(on);
    await (on ? DailyRefresh.start() : DailyRefresh.stop());
  }

  /// Takes over the settings in a backup. What it does not mention stays.
  Future<void> restore(Backup backup) async {
    if (backup.name.isNotEmpty) await setName(backup.name);
    if (backup.birthDate != null) await setBirthDate(backup.birthDate);
    if (backup.paint != null) await setPaint(WallPaint.named(backup.paint));
    final mode = ThemeMode.values.asNameMap()[backup.appearance];
    if (mode != null) await setAppearance(mode);
    final refresh = backup.dailyRefresh;
    if (refresh != null && refresh != _dailyRefresh) {
      await setDailyRefresh(refresh);
    }
  }
}
