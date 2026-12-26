import 'package:material_ui/material_ui.dart';

/// Every colour the app's own interface uses, by role.
///
/// The screen is a painted [wall]; content sits on paper [sheet]s hung on it.
/// [today] marks the present day and nothing else, as red does on a printed
/// calendar. Buttons are plain ink.
@immutable
class Shades extends ThemeExtension<Shades> {
  const Shades({
    required this.wall,
    required this.onWall,
    required this.onWallSoft,
    required this.sheet,
    required this.ink,
    required this.inkSoft,
    required this.rule,
    required this.today,
  });

  final Color wall;
  final Color onWall;
  final Color onWallSoft;
  final Color sheet;
  final Color ink;
  final Color inkSoft;

  /// Hairlines, and time that has not happened yet.
  final Color rule;
  final Color today;

  /// The strip a pad of paper hangs from.
  Color get binding => sheet.computeLuminance() > 0.4 ? ink : rule;

  @override
  Shades copyWith() => this;

  @override
  Shades lerp(Shades? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return Shades(
      wall: mix(wall, other.wall),
      onWall: mix(onWall, other.onWall),
      onWallSoft: mix(onWallSoft, other.onWallSoft),
      sheet: mix(sheet, other.sheet),
      ink: mix(ink, other.ink),
      inkSoft: mix(inkSoft, other.inkSoft),
      rule: mix(rule, other.rule),
      today: mix(today, other.today),
    );
  }
}

/// A colour to paint the wall with. The names double as the saved preference
/// and match the themes of earlier versions.
enum WallPaint {
  forest(
    'Forest',
    light: Shades(
      wall: Color(0xFF1E5B41),
      onWall: Color(0xFFF3F7F0),
      onWallSoft: Color(0xFFBFD8C8),
      sheet: Color(0xFFF4F6F0),
      ink: Color(0xFF13211A),
      inkSoft: Color(0xFF52625A),
      rule: Color(0xFFD3DACF),
      today: Color(0xFFCF3219),
    ),
    dark: Shades(
      wall: Color(0xFF0F2A1E),
      onWall: Color(0xFFEAF2EC),
      onWallSoft: Color(0xFF9DBBAA),
      sheet: Color(0xFF1A3D2D),
      ink: Color(0xFFEAF2EC),
      inkSoft: Color(0xFFA9C4B5),
      rule: Color(0xFF2F5743),
      today: Color(0xFFFF7F61),
    ),
  ),
  ocean(
    'Ocean',
    light: Shades(
      wall: Color(0xFF1B4F9C),
      onWall: Color(0xFFF1F6FC),
      onWallSoft: Color(0xFFC0D4F0),
      sheet: Color(0xFFF2F5F9),
      ink: Color(0xFF0E1C33),
      inkSoft: Color(0xFF4F5D77),
      rule: Color(0xFFD0D9E5),
      today: Color(0xFFC93418),
    ),
    dark: Shades(
      wall: Color(0xFF0B1E3D),
      onWall: Color(0xFFE8F0FB),
      onWallSoft: Color(0xFF9AB3D8),
      sheet: Color(0xFF15305C),
      ink: Color(0xFFE8F0FB),
      inkSoft: Color(0xFFA6BDDF),
      rule: Color(0xFF294A80),
      today: Color(0xFFFF8A6B),
    ),
  ),
  sunset(
    'Sunset',
    light: Shades(
      wall: Color(0xFFF0A02B),
      onWall: Color(0xFF2B1405),
      onWallSoft: Color(0xFF5A3509),
      sheet: Color(0xFFFCFAF6),
      ink: Color(0xFF2B1405),
      inkSoft: Color(0xFF6B543F),
      rule: Color(0xFFE6DDD0),
      today: Color(0xFFC4261D),
    ),
    dark: Shades(
      wall: Color(0xFF2C1A08),
      onWall: Color(0xFFFCEFD9),
      onWallSoft: Color(0xFFCDB08A),
      sheet: Color(0xFF46300F),
      ink: Color(0xFFFCEFD9),
      inkSoft: Color(0xFFD3B98F),
      rule: Color(0xFF664A20),
      today: Color(0xFFFF9A5A),
    ),
  ),
  midnight(
    'Midnight',
    light: Shades(
      wall: Color(0xFF272C5C),
      onWall: Color(0xFFEEF0FC),
      onWallSoft: Color(0xFFB4BAE3),
      sheet: Color(0xFFEDEFF8),
      ink: Color(0xFF1B1F45),
      inkSoft: Color(0xFF555B83),
      rule: Color(0xFFCDD2E8),
      today: Color(0xFFC03F0B),
    ),
    dark: Shades(
      wall: Color(0xFF12142B),
      onWall: Color(0xFFECEEFB),
      onWallSoft: Color(0xFFA3A9D6),
      sheet: Color(0xFF20244B),
      ink: Color(0xFFECEEFB),
      inkSoft: Color(0xFFA9AFDB),
      rule: Color(0xFF363C70),
      today: Color(0xFFFFC145),
    ),
  ),
  rose(
    'Rose',
    light: Shades(
      wall: Color(0xFFE9A3B3),
      onWall: Color(0xFF3B0D1D),
      onWallSoft: Color(0xFF63283A),
      sheet: Color(0xFFFCF7F8),
      ink: Color(0xFF3B0D1D),
      inkSoft: Color(0xFF75505C),
      rule: Color(0xFFE8D6DB),
      today: Color(0xFFB0113C),
    ),
    dark: Shades(
      wall: Color(0xFF300F1B),
      onWall: Color(0xFFFBE6EB),
      onWallSoft: Color(0xFFCF9FAD),
      sheet: Color(0xFF4A1C2C),
      ink: Color(0xFFFBE6EB),
      inkSoft: Color(0xFFD6A8B6),
      rule: Color(0xFF6B3044),
      today: Color(0xFFFF8FA8),
    ),
  );

  const WallPaint(this.label, {required this.light, required this.dark});

  final String label;
  final Shades light;
  final Shades dark;

  Shades shades(Brightness b) => b == Brightness.dark ? dark : light;

  static WallPaint named(String? name) =>
      values.firstWhere((p) => p.label == name, orElse: () => forest);
}
