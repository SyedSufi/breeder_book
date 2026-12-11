import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/app_prefs.dart';

/// Saved as plain text in [AppPrefs]; anything unknown means "follow the phone".
ThemeMode themeModeFromName(String? name) {
  switch (name) {
    case 'light':
      return ThemeMode.light;
    case 'dark':
      return ThemeMode.dark;
    default:
      return ThemeMode.system;
  }
}

String themeModeName(ThemeMode mode) => mode.name;

/// Current app theme mode (System / Light / Dark). Persisted by the Appearance card.
final themeModeProvider =
    StateProvider<ThemeMode>((ref) => themeModeFromName(AppPrefs.themeMode));
