import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/wall_calendar.dart';
import 'wall_paint.dart';

/// A ready-made set of wallpaper colours.
class LookPreset {
  const LookPreset(
    this.name,
    this.background,
    this.marks,
    this.today,
    this.text,
  );

  final String name;
  final int background;
  final int marks;
  final int today;
  final int text;

  WallpaperLook applyTo(WallpaperLook look) => look.copyWith(
    background: background,
    marks: marks,
    today: today,
    text: text,
  );

  bool matches(WallpaperLook look) => applyTo(look).sameColors(look);
}

const lookPresets = [
  LookPreset('Ink', 0xFF0D0D0D, 0xFFFFFFFF, 0xFFFF5A3C, 0xFFFFFFFF),
  LookPreset('Paper', 0xFFF4F1EA, 0xFF1C1B19, 0xFFD4351C, 0xFF1C1B19),
  LookPreset('Forest', 0xFF123A2A, 0xFFDDF0E2, 0xFFFF8A5C, 0xFFEAF5EC),
  LookPreset('Ocean', 0xFF0F2F66, 0xFFDCE9FB, 0xFFFFB13D, 0xFFEAF2FD),
  LookPreset('Sunset', 0xFFF0A02B, 0xFF2B1405, 0xFFB3151B, 0xFF2B1405),
  LookPreset('Midnight', 0xFF14173A, 0xFFC9CEF7, 0xFFFFC145, 0xFFECEEFB),
  LookPreset('Rose', 0xFFE9A3B3, 0xFF3B0D1D, 0xFFA30B34, 0xFF3B0D1D),
  LookPreset('Clay', 0xFF7A2E1D, 0xFFFBE3D4, 0xFFFFC94A, 0xFFFFF1E8),
  LookPreset('Sky', 0xFFA9CBE8, 0xFF10263D, 0xFFB92A15, 0xFF10263D),
  LookPreset('Black', 0xFF000000, 0xFFE8E8E8, 0xFFFFD23F, 0xFFE8E8E8),
];

/// New wallpapers start out matching the app.
LookPreset presetFor(WallPaint paint) =>
    lookPresets.firstWhere((p) => p.name == paint.label);

/// Colours offered one by one, light to dark.
const swatches = [
  0xFFFFFFFF, 0xFFF4F1EA, 0xFFC9CEF7, 0xFFA9CBE8, 0xFFBFE3D0, 0xFFE9A3B3, //
  0xFFFFD23F, 0xFFF0A02B, 0xFFFF8A5C, 0xFFFF5A3C, 0xFFD4351C, 0xFFB0113C, //
  0xFF4FA3FF, 0xFF1B4F9C, 0xFF2FA36B, 0xFF1E5B41, 0xFF7A2E1D, 0xFF272C5C, //
  0xFF14173A, 0xFF123A2A, 0xFF2B1405, 0xFF3A3A3A, 0xFF0D0D0D, 0xFF000000, //
];

const swatchNames = [
  'White', 'Paper', 'Lavender', 'Sky', 'Mint', 'Pink', //
  'Yellow', 'Amber', 'Peach', 'Coral', 'Red', 'Raspberry', //
  'Bright blue', 'Blue', 'Green', 'Forest', 'Clay', 'Indigo', //
  'Midnight', 'Pine', 'Brown', 'Grey', 'Ink', 'Black', //
];

/// WCAG contrast ratio, 1 to 21.
double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}
