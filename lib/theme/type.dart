import 'package:flutter/painting.dart';

/// Archivo is a variable font with a weight and a width axis. The app uses
/// one family throughout: narrow and heavy for figures, normal for text.
const appFont = 'Archivo';

/// Height of Archivo's figures as a share of the font size, for sizing and
/// placing big numerals by what the eye sees rather than by line box.
const figureHeight = 0.686;

TextStyle archivo({
  required double size,
  double weight = 450,
  double width = 100,
  Color? color,
  double? height,
  // Set, not left null, or Material's own tracking shows through.
  double spacing = 0,
  bool tabular = false,
}) => TextStyle(
  fontFamily: appFont,
  fontSize: size,
  fontVariations: [FontVariation('wght', weight), FontVariation('wdth', width)],
  fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
  color: color,
  height: height,
  letterSpacing: spacing,
);

/// The numeral style: the condensed black figures of a tear-off calendar.
TextStyle figures(double size, {Color? color}) => archivo(
  size: size,
  weight: 850,
  width: 62,
  color: color,
  height: 1,
  spacing: -size * 0.012,
);
