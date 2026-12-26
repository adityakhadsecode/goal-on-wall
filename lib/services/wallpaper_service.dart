import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:goal_on_wall_android/goal_on_wall_android.dart';
import 'package:share_plus/share_plus.dart';

import '../models/wall_calendar.dart';
import '../painters/wallpaper_painter.dart';

/// Draws wallpapers to PNG and hands them to the phone.
class WallpaperService {
  /// Only Android lets an app set the wallpaper.
  static bool get canSetWallpaper =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<Uint8List> render({
    required WallCalendar calendar,
    required DateTime today,
    required ui.Size size,
  }) async {
    final recorder = ui.PictureRecorder();
    WallpaperPainter(
      calendar: calendar,
      today: today,
    ).paint(ui.Canvas(recorder), size);
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      size.width.round(),
      size.height.round(),
    );
    picture.dispose();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return bytes!.buffer.asUint8List();
  }

  /// Throws when the phone does not take it.
  static Future<void> setWallpaper(Uint8List png, ScreenTarget target) =>
      GoalOnWallAndroid.setWallpaper(
        png,
        lock: target != ScreenTarget.home,
        home: target != ScreenTarget.lock,
      );

  /// Opens the share sheet with the image. In browsers without one, the
  /// image is downloaded instead.
  static Future<void> share(Uint8List png, {required String text}) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(png, mimeType: 'image/png')],
        fileNameOverrides: ['goal-on-wall.png'],
        text: text,
      ),
    );
  }
}
