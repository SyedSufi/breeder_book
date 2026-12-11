import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';

/// Corner radii from the Figma design: buttons, fields and cards use 12,
/// chips and nav indicators are fully round, sheets are 24.
abstract final class AppRadii {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 12;
  static const double xl = 24;
  static const double pill = 99;
}

const String kFontFamily = 'Inter';

/// Natural shadow tokens from MASTER.md.
abstract final class AppShadows {
  static List<BoxShadow> sm(Color ink) => [
        BoxShadow(
          color: ink.withValues(alpha: 0.05),
          blurRadius: 2,
          offset: const Offset(0, 1),
        ),
      ];

  static List<BoxShadow> md(Color ink) => [
        BoxShadow(
          color: ink.withValues(alpha: 0.10),
          blurRadius: 6,
          offset: const Offset(0, 4),
        ),
      ];

  static List<BoxShadow> lg(Color ink) => [
        BoxShadow(
          color: ink.withValues(alpha: 0.10),
          blurRadius: 15,
          offset: const Offset(0, 10),
        ),
      ];
}

ThemeData buildAppTheme() => _build(AppColors.lightScheme(), Brightness.light);

ThemeData buildAppDarkTheme() =>
    _build(AppColors.darkScheme(), Brightness.dark);

ThemeData _build(ColorScheme scheme, Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final scaffoldBg = isDark ? AppColors.darkBackground : AppColors.background;
  final border = isDark ? AppColors.darkBorder : AppColors.border;
  final pale = isDark ? AppColors.darkMuted : AppColors.muted;

  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: kFontFamily,
    scaffoldBackgroundColor: scaffoldBg,
    canvasColor: scaffoldBg,
    dividerColor: border,
  );

  TextStyle t(double size, FontWeight w,
          {double? height, Color? color, double? letterSpacing}) =>
      TextStyle(
        fontFamily: kFontFamily,
        fontSize: size,
        fontWeight: w,
        height: height,
        color: color ?? scheme.onSurface,
        letterSpacing: letterSpacing,
      );

  // Sizes and weights read from the Figma frames (Inter 10-22).
  final textTheme = base.textTheme.copyWith(
    headlineLarge: t(28, FontWeight.w700, height: 1.2),
    headlineMedium: t(24, FontWeight.w700, height: 1.2),
    headlineSmall: t(22, FontWeight.w700, height: 1.25),
    titleLarge: t(22, FontWeight.w700, height: 1.2),
    titleMedium: t(16, FontWeight.w600, height: 1.3),
    titleSmall: t(14, FontWeight.w600, height: 1.3),
    bodyLarge: t(14, FontWeight.w400, height: 1.5),
    bodyMedium: t(14, FontWeight.w400, height: 1.5),
    bodySmall:
        t(12, FontWeight.w400, height: 1.5, color: scheme.onSurfaceVariant),
    labelLarge: t(14, FontWeight.w600),
    labelMedium: t(12, FontWeight.w600),
    labelSmall: t(10, FontWeight.w700),
  );

  final fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadii.md),
    borderSide: BorderSide(color: border),
  );
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadii.md),
  );
  final buttonText =
      t(14, FontWeight.w600, color: Colors.transparent).copyWith(color: null);

  return base.copyWith(
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: scaffoldBg,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      systemOverlayStyle:
          (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
              .copyWith(statusBarColor: Colors.transparent),
      titleTextStyle: textTheme.titleLarge,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      elevation: 0,
      height: 80,
      indicatorColor: pale,
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return t(
          12,
          selected ? FontWeight.w700 : FontWeight.w400,
          color: selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
        );
      }),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      elevation: 2,
      focusElevation: 3,
      highlightElevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      extendedPadding: const EdgeInsets.symmetric(horizontal: 16),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        minimumSize: const Size(64, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        textStyle: buttonText,
        shape: buttonShape,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 0,
        minimumSize: const Size(64, 48),
        textStyle: buttonText,
        shape: buttonShape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.primary,
        minimumSize: const Size(64, 48),
        side: BorderSide(color: border),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        textStyle: buttonText,
        shape: buttonShape,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: scheme.primary,
        minimumSize: const Size(48, 48),
        textStyle: buttonText,
        shape: buttonShape,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface,
      border: fieldBorder,
      enabledBorder: fieldBorder,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: BorderSide(color: scheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: BorderSide(color: scheme.error, width: 1.5),
      ),
      hintStyle: t(14, FontWeight.w400, color: scheme.onSurfaceVariant),
      labelStyle: t(14, FontWeight.w400, color: scheme.onSurfaceVariant),
      errorStyle: t(12, FontWeight.w400, color: scheme.error),
      constraints: const BoxConstraints(minHeight: 52),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    ),
    cardTheme: CardThemeData(
      color: scheme.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        side: BorderSide(color: border),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: pale,
      selectedColor: pale,
      checkmarkColor: scheme.onPrimaryContainer,
      labelStyle: t(12, FontWeight.w600, color: scheme.onPrimaryContainer),
      secondaryLabelStyle:
          t(12, FontWeight.w600, color: scheme.onPrimaryContainer),
      side: BorderSide.none,
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 4),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.inverseSurface,
      contentTextStyle:
          t(14, FontWeight.w400, color: scheme.onInverseSurface, height: 1.4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.xl),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
      ),
      showDragHandle: true,
    ),
    listTileTheme: ListTileThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      iconColor: scheme.primary,
      titleTextStyle: t(14, FontWeight.w600),
      subtitleTextStyle:
          t(12, FontWeight.w400, color: scheme.onSurfaceVariant, height: 1.4),
    ),
    dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
    focusColor: scheme.primary.withValues(alpha: 0.18),
  );
}
