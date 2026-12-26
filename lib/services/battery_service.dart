import 'package:flutter/services.dart';

/// Android's battery-optimisation state, via MainActivity. Aggressive battery
/// managers (Xiaomi, Oppo, OnePlus) otherwise stop the daily refresh.
class BatteryService {
  static const _channel = MethodChannel('goal_on_wall/battery');

  /// Null when it cannot be told, e.g. on other platforms.
  static Future<bool?> isUnrestricted() async {
    try {
      return await _channel.invokeMethod<bool>(
        'isIgnoringBatteryOptimizations',
      );
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// False when the phone has no such settings screen.
  static Future<bool> openSettings() async {
    try {
      return await _channel.invokeMethod<bool>(
            'openBatteryOptimizationSettings',
          ) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
