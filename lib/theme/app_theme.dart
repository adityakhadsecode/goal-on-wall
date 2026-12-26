import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'type.dart';
import 'wall_paint.dart';

/// Paper has crisp corners.
const sheetRadius = BorderRadius.all(Radius.circular(6));

extension AppThemeContext on BuildContext {
  Shades get shades => Theme.of(this).extension<Shades>()!;

  /// Text on paper.
  TextTheme get text => Theme.of(this).textTheme;

  /// Text straight on the wall.
  TextTheme get wallText {
    final s = shades;
    return text.apply(bodyColor: s.onWall, displayColor: s.onWall);
  }
}

ThemeData buildTheme(WallPaint paint, Brightness brightness) {
  final s = paint.shades(brightness);
  final text = TextTheme(
    headlineLarge: archivo(size: 32, weight: 750, height: 1.1, spacing: -0.4),
    headlineSmall: archivo(size: 24, weight: 700, height: 1.15, spacing: -0.2),
    titleLarge: archivo(size: 20, weight: 700, height: 1.2),
    titleMedium: archivo(size: 16, weight: 650, height: 1.3),
    titleSmall: archivo(size: 14, weight: 650, height: 1.3),
    bodyLarge: archivo(size: 16, height: 1.45),
    bodyMedium: archivo(size: 14.5, height: 1.45),
    bodySmall: archivo(size: 13, weight: 480, height: 1.35),
    labelLarge: archivo(size: 15.5, weight: 650, height: 1.2),
    labelMedium: archivo(size: 13, weight: 600, height: 1.2),
    labelSmall: archivo(size: 11.5, weight: 600, height: 1.2),
  ).apply(bodyColor: s.ink, displayColor: s.ink);

  final scheme = ColorScheme(
    brightness: brightness,
    primary: s.ink,
    onPrimary: s.sheet,
    secondary: s.ink,
    onSecondary: s.sheet,
    secondaryContainer: s.rule,
    onSecondaryContainer: s.ink,
    error: s.today,
    onError: s.sheet,
    surface: s.sheet,
    onSurface: s.ink,
    onSurfaceVariant: s.inkSoft,
    surfaceContainerHigh: s.sheet,
    surfaceContainerHighest: s.rule,
    outline: s.inkSoft,
    outlineVariant: s.rule,
  );

  const buttonShape = RoundedRectangleBorder(borderRadius: sheetRadius);
  final field = OutlineInputBorder(
    borderRadius: sheetRadius,
    borderSide: BorderSide(color: s.inkSoft.withValues(alpha: 0.55)),
  );

  return ThemeData(
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: appFont,
    textTheme: text,
    extensions: [s],
    scaffoldBackgroundColor: s.wall,
    canvasColor: s.sheet,
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: s.wall,
      foregroundColor: s.onWall,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleLarge!.copyWith(color: s.onWall),
      systemOverlayStyle: overlayFor(s),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: s.ink,
        foregroundColor: s.sheet,
        disabledBackgroundColor: s.rule,
        disabledForegroundColor: s.inkSoft,
        minimumSize: const Size(64, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: buttonShape,
        textStyle: text.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style:
          OutlinedButton.styleFrom(
            foregroundColor: s.ink,
            disabledForegroundColor: s.inkSoft,
            minimumSize: const Size(64, 52),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            shape: buttonShape,
            textStyle: text.labelLarge,
          ).copyWith(
            side: WidgetStateProperty.resolveWith(
              (states) => BorderSide(
                color: states.contains(WidgetState.disabled) ? s.rule : s.ink,
                width: 1.5,
              ),
            ),
          ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: s.ink,
        minimumSize: const Size(48, 48),
        shape: buttonShape,
        textStyle: text.labelLarge,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      border: field,
      enabledBorder: field,
      focusedBorder: field.copyWith(
        borderSide: BorderSide(color: s.ink, width: 2),
      ),
      labelStyle: text.bodyLarge!.copyWith(color: s.inkSoft),
      floatingLabelStyle: text.bodyMedium!.copyWith(color: s.ink),
      hintStyle: text.bodyLarge!.copyWith(color: s.inkSoft),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? s.sheet : s.inkSoft,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? s.ink : Colors.transparent,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? s.ink : s.inkSoft,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        shape: const WidgetStatePropertyAll(buttonShape),
        minimumSize: const WidgetStatePropertyAll(Size(0, 46)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 5),
        ),
        textStyle: WidgetStatePropertyAll(text.labelMedium),
        side: WidgetStatePropertyAll(BorderSide(color: s.ink, width: 1.5)),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? s.sheet : s.ink,
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? s.ink
              : Colors.transparent,
        ),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: s.sheet,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: s.inkSoft.withValues(alpha: 0.5),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      constraints: const BoxConstraints(maxWidth: 560),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: s.sheet,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(10)),
      ),
      titleTextStyle: text.titleLarge,
      contentTextStyle: text.bodyMedium!.copyWith(color: s.inkSoft),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: s.sheet,
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: s.ink,
      headerForegroundColor: s.sheet,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(10)),
      ),
      headerHeadlineStyle: text.headlineSmall,
      headerHelpStyle: text.bodyMedium,
      dayStyle: text.bodyMedium,
      weekdayStyle: text.labelMedium,
      yearStyle: text.bodyLarge,
      todayForegroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? s.sheet : s.today,
      ),
      todayBorder: BorderSide(color: s.today, width: 1.5),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: s.ink,
      contentTextStyle: text.bodyMedium!.copyWith(color: s.sheet),
      actionTextColor: s.sheet,
      shape: buttonShape,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: s.ink, borderRadius: sheetRadius),
      textStyle: text.bodySmall!.copyWith(color: s.sheet),
    ),
    dividerTheme: DividerThemeData(color: s.rule, thickness: 1, space: 1),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: s.ink),
    popupMenuTheme: PopupMenuThemeData(
      color: s.sheet,
      surfaceTintColor: Colors.transparent,
      shape: buttonShape,
      textStyle: text.bodyLarge,
    ),
  );
}

/// Status and navigation bar icons that stay legible on the wall.
SystemUiOverlayStyle overlayFor(Shades s) {
  final darkWall =
      ThemeData.estimateBrightnessForColor(s.wall) == Brightness.dark;
  return (darkWall ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
      .copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
      );
}

/// A filled button for use directly on the wall.
ButtonStyle onWallFilled(Shades s) =>
    FilledButton.styleFrom(backgroundColor: s.onWall, foregroundColor: s.wall);

ButtonStyle onWallOutlined(Shades s) => OutlinedButton.styleFrom(
  foregroundColor: s.onWall,
  side: BorderSide(color: s.onWallSoft, width: 1.5),
);
