import 'package:flutter/material.dart';

/// BirdsRecord palette. Light values are the Figma "Bird Mvp" tokens
/// (color/primary, color/dark, color/pale, color/muted, color/text,
/// color/surface, color/border, color/background). Figma has no dark theme,
/// so the dark values are derived from the same teal family.
abstract final class AppColors {
  // —— Light (Figma) ——
  static const Color primary = Color(0xFF087F78); // color/primary
  static const Color primaryDark = Color(0xFF075E59); // color/dark
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color secondary = Color(0xFF075E59);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color accent = Color(0xFFD97706);
  static const Color onAccent = Color(0xFF000000);
  static const Color background = Color(0xFFF7FAF8); // color/background
  static const Color foreground = Color(0xFF172B2A); // color/text
  static const Color card = Color(0xFFFFFFFF); // color/surface
  static const Color muted = Color(0xFFE8F2ED); // color/pale
  static const Color mutedForeground = Color(0xFF657573); // color/muted
  static const Color border = Color(0xFFE1EAE6); // color/border
  static const Color destructive = Color(0xFFB73D3A); // color/error
  static const Color errorBackground =
      Color(0xFFFCECE9); // color/errorbackground
  static const Color onDestructive = Color(0xFFFFFFFF);
  static const Color ring = Color(0xFF087F78);

  // —— Dark (derived, same teal family) ——
  static const Color darkBackground = Color(0xFF0C1918);
  static const Color darkForeground = Color(0xFFE8F2ED);
  static const Color darkCard = Color(0xFF132423);
  static const Color darkMuted = Color(0xFF1A2F2E);
  static const Color darkMutedForeground = Color(0xFF8FA6A3);
  static const Color darkBorder = Color(0xFF28403E);
  static const Color darkPrimary = Color(0xFF3EC9BD);
  static const Color darkOnPrimary = Color(0xFF04211F);
  static const Color darkPrimaryDark = Color(0xFF9EE6DF);
  static const Color darkSecondary = Color(0xFF5EEAD4);
  static const Color darkAccent = Color(0xFFFBBF24);
  static const Color darkError = Color(0xFFFF9A94);
  static const Color darkErrorBackground = Color(0xFF3A1D1C);

  /// Aliases used by shell / older call sites.
  static const Color surface = card;
  static const Color onSurface = foreground;
  static const Color primaryCta = primary;

  static ColorScheme lightScheme() {
    return const ColorScheme(
      brightness: Brightness.light,
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: muted,
      onPrimaryContainer: primaryDark,
      secondary: secondary,
      onSecondary: onPrimary,
      secondaryContainer: muted,
      onSecondaryContainer: primaryDark,
      tertiary: accent,
      onTertiary: onAccent,
      tertiaryContainer: Color(0xFFFEF3C7),
      onTertiaryContainer: Color(0xFF78350F),
      error: destructive,
      onError: onDestructive,
      errorContainer: errorBackground,
      onErrorContainer: destructive,
      surface: card,
      onSurface: foreground,
      onSurfaceVariant: mutedForeground,
      outline: border,
      outlineVariant: Color(0xFFCCDAD5),
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
      inverseSurface: Color(0xFF172B2A),
      onInverseSurface: Color(0xFFF8FAFC),
      inversePrimary: Color(0xFF9EE6DF),
      surfaceTint: primary,
    );
  }

  static ColorScheme darkScheme() {
    return const ColorScheme(
      brightness: Brightness.dark,
      primary: darkPrimary,
      onPrimary: darkOnPrimary,
      primaryContainer: darkMuted,
      onPrimaryContainer: darkPrimaryDark,
      secondary: darkSecondary,
      onSecondary: darkOnPrimary,
      secondaryContainer: darkMuted,
      onSecondaryContainer: darkPrimaryDark,
      tertiary: darkAccent,
      onTertiary: Color(0xFF451A03),
      tertiaryContainer: Color(0xFF92400E),
      onTertiaryContainer: Color(0xFFFEF3C7),
      error: darkError,
      onError: Color(0xFF3A1D1C),
      errorContainer: darkErrorBackground,
      onErrorContainer: darkError,
      surface: darkCard,
      onSurface: darkForeground,
      onSurfaceVariant: darkMutedForeground,
      outline: darkBorder,
      outlineVariant: Color(0xFF3A5452),
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
      inverseSurface: Color(0xFFE8F2ED),
      onInverseSurface: Color(0xFF172B2A),
      inversePrimary: primary,
      surfaceTint: darkPrimary,
    );
  }
}
