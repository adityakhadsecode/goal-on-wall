import 'package:shared_preferences/shared_preferences.dart';

import '../models/progress.dart';

/// Preferences that belong to the person rather than to one calendar.
/// Keys written by earlier versions keep their names.
class UserPrefs {
  static const _keyBirthDate = 'gow_birthDate';
  static const _keyUserName = 'gow_userName';
  static const _keyDailyRefresh = 'gow_autoSetWallpaper';
  static const _keyPaint = 'gow_themeName';
  static const _keyAppearance = 'gow_appearance';
  static const _keyLastOpened = 'gow_lastOpened';

  static Future<SharedPreferences> get _prefs =>
      SharedPreferences.getInstance();

  static Future<DateTime?> getBirthDate() async {
    final raw = (await _prefs).getString(_keyBirthDate);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  static Future<void> saveBirthDate(DateTime? date) async {
    final prefs = await _prefs;
    if (date == null) {
      await prefs.remove(_keyBirthDate);
    } else {
      await prefs.setString(_keyBirthDate, dateOnly(date).toIso8601String());
    }
  }

  static Future<String> getUserName() async =>
      (await _prefs).getString(_keyUserName) ?? '';

  static Future<void> saveUserName(String name) async =>
      (await _prefs).setString(_keyUserName, name);

  static Future<bool> getDailyRefresh() async =>
      (await _prefs).getBool(_keyDailyRefresh) ?? true;

  static Future<void> saveDailyRefresh(bool on) async =>
      (await _prefs).setBool(_keyDailyRefresh, on);

  static Future<String?> getPaint() async =>
      (await _prefs).getString(_keyPaint);

  static Future<void> savePaint(String name) async =>
      (await _prefs).setString(_keyPaint, name);

  static Future<String?> getAppearance() async =>
      (await _prefs).getString(_keyAppearance);

  static Future<void> saveAppearance(String mode) async =>
      (await _prefs).setString(_keyAppearance, mode);

  /// The day the app was last open, so the front page knows which sheets to
  /// tear off.
  static Future<DateTime?> getLastOpened() async {
    final raw = (await _prefs).getString(_keyLastOpened);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  static Future<void> saveLastOpened(DateTime day) async =>
      (await _prefs).setString(_keyLastOpened, dateOnly(day).toIso8601String());
}
