import 'package:flutter/services.dart';

/// What the app asks of Android itself.
///
/// This is a plugin, not code in MainActivity, because the daily refresh runs
/// in a background engine that has no activity but does register plugins.
class GoalOnWallAndroid {
  static const _channel = MethodChannel('goal_on_wall/android');

  /// Throws a [PlatformException] when the phone does not take it.
  static Future<void> setWallpaper(
    Uint8List png, {
    required bool lock,
    required bool home,
  }) => _channel.invokeMethod<void>('setWallpaper', {
    'png': png,
    'lock': lock,
    'home': home,
  });

  /// Hands the home-screen widget what to count, as JSON. From then on it
  /// keeps itself on today's date.
  static Future<void> updateWidget(String snapshot) =>
      _channel.invokeMethod<void>('updateWidget', snapshot);

  /// Whether the home screen lets apps offer their widget (Android 8 and up,
  /// and not every launcher).
  static Future<bool> canPinWidget() async =>
      await _channel.invokeMethod<bool>('canPinWidget') ?? false;

  /// Asks the home screen to add the widget. It shows its own dialog.
  static Future<bool> pinWidget() async =>
      await _channel.invokeMethod<bool>('pinWidget') ?? false;

  /// Lets the person choose where to save [bytes]. False when they back out.
  /// Throws a [PlatformException] when it could not be written.
  static Future<bool> saveFile(
    Uint8List bytes, {
    required String name,
    required String mimeType,
  }) async =>
      await _channel.invokeMethod<bool>('saveFile', {
        'bytes': bytes,
        'name': name,
        'mimeType': mimeType,
      }) ??
      false;

  /// Lets the person choose a file and reads it. Null when they back out.
  /// Throws a [PlatformException] when it cannot be read or is far too large.
  static Future<Uint8List?> openFile() =>
      _channel.invokeMethod<Uint8List>('openFile');
}
